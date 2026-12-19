#include "smartonefiscal.h"

#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QTimer>
#include <QUrl>

#include "fiscaltext.h"
#include "smartoneresponse.h"

namespace {

const char *kFiscalBase = "http://127.0.0.1:8080";

const int kFiscalSaleTimeoutMs = 20000;
const int kProbeTimeoutMs = 3000;
const int kShiftCheckTimeoutMs = 8000;
const int kOpenShiftTimeoutMs = 20000;
const int kPrintCheckTimeoutMs = 20000;

// Android oprește serviciul fiscal când rămâne fără memorie (de ex. cât Payment Core e pe ecran)
// și îl repornește singur după ~30 s, uneori mai mult. Cât portul refuză conexiunea, încercăm
// din nou: serviciul nu a primit încă nimic, deci nu poate ieși un bon dublu.
const int kServiceRetryMs = 2000;
const int kServiceRetryAttempts = 60; // ~2 minute

} // namespace

SmartOneFiscal::SmartOneFiscal(QObject *parent)
    : QObject(parent)
    , m_network(new QNetworkAccessManager(this))
{
}

void SmartOneFiscal::probeFiscalService()
{
    if (m_fiscalProbeInFlight)
        return;
    m_fiscalProbeInFlight = true;

    QNetworkReply *reply = m_network->get(QNetworkRequest(QUrl(QString(kFiscalBase) + "/check-shift")));

    QTimer::singleShot(kProbeTimeoutMs, reply, [reply]() {
        if (reply->isRunning())
            reply->abort();
    });

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        const bool missing = SmartOneResponse::serviceMissing(reply);
        reply->deleteLater();
        m_fiscalProbeInFlight = false;
        emit fiscalServiceProbed(!missing);
    });
}

void SmartOneFiscal::ensureShiftOpen(const QString &employeeName, const std::function<void()> &onReady)
{
    checkShift(employeeName, onReady, 0);
}

void SmartOneFiscal::checkShift(const QString &employeeName, const std::function<void()> &onReady, int attempt)
{
    QNetworkReply *reply = m_network->get(QNetworkRequest(QUrl(QString(kFiscalBase) + "/check-shift")));

    QTimer::singleShot(kShiftCheckTimeoutMs, reply, [reply]() {
        if (reply->isRunning())
            reply->abort();
    });

    connect(reply, &QNetworkReply::finished, this, [this, reply, employeeName, onReady, attempt]() {
        if (SmartOneResponse::serviceMissing(reply)) {
            reply->deleteLater();
            if (attempt < kServiceRetryAttempts) {
                if (attempt == 0)
                    qInfo("[SmartOne] serviciul fiscal nu raspunde, asteptam sa reporneasca");
                QTimer::singleShot(kServiceRetryMs, this, [this, employeeName, onReady, attempt]() {
                    checkShift(employeeName, onReady, attempt + 1);
                });
                return;
            }
            qWarning("[SmartOne] serviciul fiscal n-a pornit in %d s", kServiceRetryAttempts * kServiceRetryMs / 1000);
            emit fiscalServiceProbed(false);
            emit fiscalSaleNotSent(tr("The fiscal service is not responding. "
                                      "Wait a minute, then issue the receipt again."));
            return;
        }

        if (attempt > 0)
            qInfo("[SmartOne] serviciul fiscal raspunde din nou (incercarea %d)", attempt + 1);
        emit fiscalServiceProbed(true);

        const QByteArray response = reply->readAll();
        reply->deleteLater();

        QJsonParseError err {};
        const QJsonDocument doc = QJsonDocument::fromJson(response, &err);
        if (err.error != QJsonParseError::NoError || !doc.isObject()) {
            qWarning("[SmartOne] check-shift: raspuns neinterpretabil, continuam");
            onReady();
            return;
        }

        const QJsonObject obj = doc.object();
        const bool open = obj.value(QStringLiteral("shift_open")).toBool(false)
            || obj.value(QStringLiteral("shiftOpen")).toBool(false);

        if (open)
            onReady();
        else
            openShift(employeeName, onReady);
    });
}

void SmartOneFiscal::openShift(const QString &employeeName, const std::function<void()> &onOpened)
{
    QNetworkRequest req { QUrl(QString(kFiscalBase) + "/open-shift") };
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));

    QJsonObject body;
    const QString employee = FiscalText::toAscii(employeeName).trimmed();
    body[QStringLiteral("employeeName")] = employee.isEmpty() ? QStringLiteral("Casier") : employee;

    QNetworkReply *reply = m_network->post(req, QJsonDocument(body).toJson(QJsonDocument::Compact));

    QTimer::singleShot(kOpenShiftTimeoutMs, reply, [reply]() {
        if (reply->isRunning())
            reply->abort();
    });

    connect(reply, &QNetworkReply::finished, this, [reply, onOpened]() {
        const QByteArray response = reply->readAll();
        reply->deleteLater();

        const QJsonObject obj = QJsonDocument::fromJson(response).object();
        const QString status = obj.value(QStringLiteral("status")).toString().toLower();
        const int code = obj.value(QStringLiteral("code")).toInt(0);

        // code -203 = "tura era deja deschisă", deci succes.
        if (status != QLatin1String("success") && code != -203)
            qWarning("[SmartOne] open-shift: raspuns neasteptat");

        onOpened();
    });
}

void SmartOneFiscal::fiscalSaleAndPrint(const FiscalReceipt &receipt, bool printOnConflict)
{
    const QJsonObject root = FiscalPayload::sale(receipt);
    const int payId = receipt.docNumber;

    QNetworkRequest req { QUrl(QString(kFiscalBase) + "/sale") };
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));

    QNetworkReply *reply = m_network->post(req, QJsonDocument(root).toJson(QJsonDocument::Compact));

    QTimer::singleShot(kFiscalSaleTimeoutMs, reply, [reply]() {
        if (reply && reply->isRunning()) {
            reply->setProperty("fiscalSaleTimedOut", true);
            reply->abort();
        }
    });

    connect(reply, &QNetworkReply::finished, this, [this, reply, payId, printOnConflict]() {
        const bool timedOut = reply->property("fiscalSaleTimedOut").toBool();
        const QString netError = (reply->error() != QNetworkReply::NoError)
            ? reply->errorString() : QString();
        const QByteArray response = reply->readAll();
        const int httpStatus = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        reply->deleteLater();

        // 409 = documentul există deja (reluare): trecem la tipărire, fără re-emitere.
        if (httpStatus == 409) {
            QString doc = QJsonDocument::fromJson(response)
                .object().value(QStringLiteral("data")).toObject()
                .value(QStringLiteral("document_number")).toString().trimmed();

            if (doc.isEmpty())
                doc = m_lastDocumentNumber.trimmed();

            if (doc.isEmpty()) {
                // isCommitted() cere un număr nevid, altfel recuperarea ar retrimite /sale la
                // nesfârșit. De verificat pe terminal dacă SmartOne trimite numărul în corpul lui
                // 409.
                doc = QString::number(payId);
                qWarning("[SmartOne] 409 fara document_number: folosim payId %d "
                         "ca marcaj - numarul fiscal real ramane necunoscut", payId);
            }

            m_lastDocumentNumber = doc;

            if (!printOnConflict) {
                emit fiscalDocumentAlreadyExists(doc);
                return;
            }

            emit fiscalDocumentCommitted(doc);

            QJsonObject printBody;
            printBody[QStringLiteral("document_number")] = doc;
            printBody[QStringLiteral("operation")] = QStringLiteral("sale");
            sendPrintCheck(printBody, true);
            return;
        }

        QJsonParseError perr {};
        const QJsonDocument respDoc = QJsonDocument::fromJson(response, &perr);
        if (perr.error != QJsonParseError::NoError || respDoc.isNull()) {
            QString reason;
            if (timedOut) {
                reason = tr("The fiscal service did not respond while issuing the receipt. "
                            "Do NOT sell again - issue this receipt again.");
            } else {
                reason = netError.isEmpty()
                    ? tr("Invalid response from the fiscal service.") : netError;
            }
            emit fiscalPrintFailed(reason);
            return;
        }

        const QJsonObject rootObj = respDoc.object();
        const QJsonObject dataObj = rootObj.value(QStringLiteral("data")).toObject();
        const QString docNum = dataObj.value(QStringLiteral("document_number")).toString().trimmed();

        if (docNum.isEmpty()) {
            QString msg = rootObj.value(QStringLiteral("message")).toString(
                dataObj.value(QStringLiteral("message")).toString());
            if (msg.trimmed().isEmpty())
                msg = tr("The fiscal service did not return a document number.");
            emit fiscalPrintFailed(msg);
            return;
        }

        m_lastDocumentNumber = docNum;
        emit fiscalDocumentCommitted(docNum);

        QJsonObject printBody;
        printBody[QStringLiteral("document_number")] = docNum;
        printBody[QStringLiteral("operation")] = QStringLiteral("sale");

        // /print_check imediat după /sale găsea uneori imprimanta ocupată.
        QTimer::singleShot(1500, this, [this, printBody]() {
            sendPrintCheck(printBody, true);
        });
    });
}

void SmartOneFiscal::reprintDocument(const QString &documentNumber)
{
    const QString doc = documentNumber.trimmed().isEmpty()
        ? m_lastDocumentNumber.trimmed() : documentNumber.trimmed();

    if (doc.isEmpty()) {
        emit fiscalPrintFailed(tr("There is no document to reprint."));
        return;
    }

    QJsonObject body;
    body[QStringLiteral("document_number")] = doc;
    body[QStringLiteral("operation")] = QStringLiteral("sale");
    sendPrintCheck(body, false);
}

void SmartOneFiscal::sendPrintCheck(const QJsonObject &body, bool allowRetry)
{
    QNetworkRequest req { QUrl(QString(kFiscalBase) + "/print_check") };
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));

    QNetworkReply *reply = m_network->post(req, QJsonDocument(body).toJson(QJsonDocument::Compact));

    QTimer::singleShot(kPrintCheckTimeoutMs, reply, [reply]() {
        if (reply->isRunning())
            reply->abort();
    });

    connect(reply, &QNetworkReply::finished, this, [this, reply, body, allowRetry]() {
        const bool netError = (reply->error() != QNetworkReply::NoError);
        const QString errorString = reply->errorString();
        const QByteArray response = reply->readAll();
        reply->deleteLater();

        if (netError) {
            if (allowRetry) {
                QTimer::singleShot(2000, this, [this, body]() {
                    sendPrintCheck(body, false);
                });
                return;
            }
            emit fiscalPrintFailed(errorString.isEmpty()
                ? tr("Network error while printing the receipt.") : errorString);
            return;
        }

        const SmartOneResponse::PrintResult result = SmartOneResponse::print(response);
        if (result.ok)
            emit fiscalPrintSuccessful();
        else
            emit fiscalPrintFailed(result.reason);
    });
}
