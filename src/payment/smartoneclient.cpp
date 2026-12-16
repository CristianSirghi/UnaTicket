#include "smartoneclient.h"

#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QTimer>
#include <QUrl>
#include <QHash>
#include <QtMath>

#include <limits>

namespace {

const char *kFiscalBase = "http://127.0.0.1:8080";
const char *kPosBase = "http://127.0.0.1:8888";

const int kFiscalSaleTimeoutMs = 20000;
const int kCardCheckTimeoutMs = 5000;
const int kProbeTimeoutMs = 3000;
const int kShiftCheckTimeoutMs = 8000;
const int kOpenShiftTimeoutMs = 20000;
const int kPrintCheckTimeoutMs = 20000;

// Doar erorile de conexiune: un 404/500 dovedește că serviciul există, un timeout doar că e lent.
bool serviceMissing(QNetworkReply *reply)
{
    const QNetworkReply::NetworkError err = reply->error();
    return err == QNetworkReply::ConnectionRefusedError
        || err == QNetworkReply::HostNotFoundError;
}

int toBani(double amount)
{
    return static_cast<int>(qRound(amount * 100.0));
}

// Literele UAMenu (CODTVA) sunt chiar codurile SmartOne: A=20, B=8, C=6, D=0. Nu folosi
// Unirest_Util.vat_percent_by_letter: dă 10 pentru C.
bool taxForCode(const QString &code, QString *letter, int *prcX100, double *rate)
{
    const QString c = code.trimmed().toUpper();
    if (c == QLatin1String("0")) {
        *letter = QStringLiteral("0"); *prcX100 = 0;    *rate = 0.00;
    } else if (c == QLatin1String("B")) {
        *letter = QStringLiteral("B"); *prcX100 = 800;  *rate = 0.08;
    } else if (c == QLatin1String("C")) {
        *letter = QStringLiteral("C"); *prcX100 = 600;  *rate = 0.06;
    } else if (c == QLatin1String("D")) {
        *letter = QStringLiteral("D"); *prcX100 = 0;    *rate = 0.00;
    } else if (c == QLatin1String("A")) {
        *letter = QStringLiteral("A"); *prcX100 = 2000; *rate = 0.20;
    } else {
        // Cod necunoscut -> cota standard (mai bine prea mult TVA declarat decât prea puțin).
        *letter = QStringLiteral("A"); *prcX100 = 2000; *rate = 0.20;
        return false;
    }
    return true;
}

// sumă × r/(1+r): prețurile UAMenu includ TVA.
int taxFromInclusive(int amountBani, double rate)
{
    return static_cast<int>(qRound(amountBani * rate / (1.0 + rate)));
}

QString paymentName(const QString &payType)
{
    if (payType == QLatin1String("C"))
        return QStringLiteral("Numerar");
    if (payType == QLatin1String("V"))
        return QStringLiteral("Card");
    return QStringLiteral("Necunoscut");
}

} // namespace

SmartOneClient::SmartOneClient(QObject *parent)
    : QObject(parent)
    , m_network(new QNetworkAccessManager(this))
{
}

void SmartOneClient::probeFiscalService()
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
        const bool missing = serviceMissing(reply);
        reply->deleteLater();
        m_fiscalProbeInFlight = false;
        emit fiscalServiceProbed(!missing);
    });
}

void SmartOneClient::probePosService()
{
    if (m_posProbeInFlight)
        return;
    m_posProbeInFlight = true;

    QNetworkReply *reply = m_network->get(QNetworkRequest(QUrl(QString(kPosBase) + "/")));

    QTimer::singleShot(kProbeTimeoutMs, reply, [reply]() {
        if (reply->isRunning())
            reply->abort();
    });

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        const bool missing = serviceMissing(reply);
        reply->deleteLater();
        m_posProbeInFlight = false;
        emit posServiceProbed(!missing);
    });
}

void SmartOneClient::ensureShiftOpen(const std::function<void()> &onReady)
{
    QNetworkReply *reply = m_network->get(QNetworkRequest(QUrl(QString(kFiscalBase) + "/check-shift")));

    QTimer::singleShot(kShiftCheckTimeoutMs, reply, [reply]() {
        if (reply->isRunning())
            reply->abort();
    });

    connect(reply, &QNetworkReply::finished, this, [this, reply, onReady]() {
        if (serviceMissing(reply)) {
            reply->deleteLater();
            emit fiscalServiceProbed(false);
            emit fiscalSaleNotSent(tr("The fiscal service is not available on this terminal. "
                                      "The receipt can only be issued on a SmartOne terminal "
                                      "with fiscal memory."));
            return;
        }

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
            openShift(onReady);
    });
}

void SmartOneClient::openShift(const std::function<void()> &onOpened)
{
    QNetworkRequest req { QUrl(QString(kFiscalBase) + "/open-shift") };
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));

    QJsonObject body;
    body[QStringLiteral("employeeName")] = QStringLiteral("Casier");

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

void SmartOneClient::startCardPayment(int payId, double amount)
{
    QNetworkRequest req { QUrl(QString(kPosBase) + "/sale") };
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));

    QJsonObject body;
    body[QStringLiteral("pay_id")] = payId;
    body[QStringLiteral("currency_name")] = QStringLiteral("MDL");
    body[QStringLiteral("amount")] = toBani(amount);
    // Trebuie să fie identic cu `package` din AndroidManifest.xml.
    body[QStringLiteral("package_name")] = QStringLiteral("md.una.unaticket");

    // Fără termen, intenționat: o expirare ar raporta "n-a plecat" cât banca poate debita cardul.
    QNetworkReply *reply = m_network->post(req, QJsonDocument(body).toJson(QJsonDocument::Compact));

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        const bool ok = (reply->error() == QNetworkReply::NoError);
        const bool missing = serviceMissing(reply);
        const QString detail = ok ? QString::fromUtf8(reply->readAll()) : reply->errorString();
        reply->deleteLater();

        if (ok || missing)
            emit posServiceProbed(ok);

        emit cardSaleDispatched(ok, detail);
    });
}

void SmartOneClient::checkCardPayment(int payId)
{
    QNetworkRequest req { QUrl(QString(kPosBase) + "/check") };
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));

    QJsonObject body;
    body[QStringLiteral("pay_id")] = payId;

    QNetworkReply *reply = m_network->post(req, QJsonDocument(body).toJson(QJsonDocument::Compact));

    QTimer::singleShot(kCardCheckTimeoutMs, reply, [reply]() {
        if (reply->isRunning())
            reply->abort();
    });

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            emit cardCheckNotReady();
            return;
        }

        const QByteArray response = reply->readAll();
        reply->deleteLater();

        const QJsonObject obj = QJsonDocument::fromJson(response).object();
        const QString status = obj.value(QStringLiteral("status")).toString().toLower();
        const QJsonValue data = obj.value(QStringLiteral("data"));

        if (status == QLatin1String("success") && data.isObject() && !data.toObject().isEmpty()) {
            emit cardCheckConfirmed(data.toObject());
        } else if (status == QLatin1String("error")) {
            const QJsonObject d = data.toObject();
            QString reason = d.value(QStringLiteral("error")).toString();
            if (reason.isEmpty())
                reason = d.value(QStringLiteral("status")).toString();
            emit cardCheckDeclined(reason);
        } else {
            emit cardCheckNotReady();
        }
    });
}

QString SmartOneClient::fiscalText(const QString &text)
{
    static const QHash<QChar, QString> cyrillic = [] {
        const char *pairs[][2] = {
            { "а", "a" }, { "б", "b" }, { "в", "v" }, { "г", "g" }, { "д", "d" },
            { "е", "e" }, { "ё", "e" }, { "ж", "zh" }, { "з", "z" }, { "и", "i" },
            { "й", "i" }, { "к", "k" }, { "л", "l" }, { "м", "m" }, { "н", "n" },
            { "о", "o" }, { "п", "p" }, { "р", "r" }, { "с", "s" }, { "т", "t" },
            { "у", "u" }, { "ф", "f" }, { "х", "h" }, { "ц", "ts" }, { "ч", "ch" },
            { "ш", "sh" }, { "щ", "shch" }, { "ъ", "" }, { "ы", "y" }, { "ь", "" },
            { "э", "e" }, { "ю", "iu" }, { "я", "ia" },
            { "і", "i" }, { "ї", "i" }, { "є", "ie" }, { "ґ", "g" },
        };
        QHash<QChar, QString> map;
        for (const auto &p : pairs)
            map.insert(QString::fromUtf8(p[0]).at(0), QString::fromLatin1(p[1]));
        return map;
    }();
    static const QHash<QChar, QChar> latin = [] {
        const char *pairs[][2] = {
            { "ß", "s" }, { "æ", "a" }, { "Æ", "A" }, { "œ", "o" }, { "Œ", "O" },
            { "ø", "o" }, { "Ø", "O" }, { "đ", "d" }, { "Đ", "D" }, { "ð", "d" },
            { "Ð", "D" }, { "ħ", "h" }, { "Ħ", "H" }, { "ı", "i" }, { "ł", "l" },
            { "Ł", "L" }, { "ŧ", "t" }, { "Ŧ", "T" }, { "þ", "t" }, { "Þ", "T" },
        };
        QHash<QChar, QChar> map;
        for (const auto &p : pairs)
            map.insert(QString::fromUtf8(p[0]).at(0), QString::fromUtf8(p[1]).at(0));
        return map;
    }();
    static const QHash<QChar, QString> punctuation = [] {
        const char *pairs[][2] = {
            { "„", "\"" }, { "“", "\"" }, { "”", "\"" }, { "«", "\"" }, { "»", "\"" },
            { "‘", "'" }, { "’", "'" }, { "‚", "'" }, { "–", "-" }, { "—", "-" },
            { "…", "..." }, { "№", "N" }, { "\xC2\xA0", " " }, { "·", "." },
        };
        QHash<QChar, QString> map;
        for (const auto &p : pairs)
            map.insert(QString::fromUtf8(p[0]).at(0), QString::fromUtf8(p[1]));
        return map;
    }();

    QString out;
    out.reserve(text.size());
    for (const QChar c : text) {
        if (c.unicode() < 0x80) {
            out.append(c);
            continue;
        }
        const QChar lower = c.toLower();
        const auto cyr = cyrillic.constFind(lower);
        if (cyr != cyrillic.constEnd()) {
            QString t = cyr.value();
            if (c != lower && !t.isEmpty())
                t[0] = t.at(0).toUpper();
            out.append(t);
            continue;
        }
        const auto lat = latin.constFind(c);
        if (lat != latin.constEnd()) {
            out.append(lat.value());
            continue;
        }
        const auto punct = punctuation.constFind(c);
        if (punct != punctuation.constEnd()) {
            out.append(punct.value());
            continue;
        }
        for (const QChar d : QString(c).normalized(QString::NormalizationForm_KD)) {
            if (d.unicode() < 0x80)
                out.append(d);
        }
    }
    return out;
}

QJsonObject SmartOneClient::buildSalePayload(int payId,
                                             const QVariantList &lines,
                                             double total,
                                             const QString &payType,
                                             double change,
                                             const QString &employeeName)
{
    QJsonObject root;
    root[QStringLiteral("date")] = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"));
    // docNumber = payId (contorul intern), nu numărul comenzii; idempotența vine din
    // pending_fiscal.json (409 la reluare).
    root[QStringLiteral("docNumber")] = QString::number(payId);
    const QString employee = fiscalText(employeeName).trimmed();
    root[QStringLiteral("employeeName")] = employee.isEmpty()
        ? QStringLiteral("Chelner") : employee;
    root[QStringLiteral("departmentName")] = QStringLiteral("Restaurant");
    root[QStringLiteral("amount")] = toBani(total);
    root[QStringLiteral("currency")] = QStringLiteral("MDL");
    root[QStringLiteral("printFooter")] = QStringLiteral("Multumim pentru vizita!\nuna.md");
    root[QStringLiteral("genPreview")] = false;

    QJsonArray items;
    QMap<QString, QJsonObject> taxSummary;

    for (const QVariant &lineVar : lines) {
        const QVariantMap line = lineVar.toMap();

        const double qty = line.value(QStringLiteral("CANT")).toDouble();
        const double unitPrice = line.value(QStringLiteral("CLCPRETT")).toDouble();
        // Suma liniei vine din Oracle, ca bonul să nu difere de comandă prin rotunjiri.
        const double lineTotal = line.value(QStringLiteral("CLCSUMAT")).toDouble();

        if (qty <= 0.0)
            continue;

        QString letter;
        int prcX100 = 0;
        double rate = 0.0;
        const bool knownLetter =
            taxForCode(line.value(QStringLiteral("CODTVA")).toString(), &letter, &prcX100, &rate);

        // TVA_PRC nu e trimis azi: vat_percent_by_letter dă 10 pentru C. Zero e cotă validă, deci
        // se verifică steagul de conversie.
        bool prcOk = false;
        const double dbPrc = line.value(QStringLiteral("TVA_PRC")).toDouble(&prcOk);
        if (knownLetter && prcOk && dbPrc >= 0.0 && dbPrc <= 100.0) {
            prcX100 = static_cast<int>(qRound(dbPrc * 100.0));
            rate = dbPrc / 100.0;
        }

        const int amountBani = toBani(lineTotal);
        const int taxBani = taxFromInclusive(amountBani, rate);

        qInfo("[SmartOne][TVA] cod=%s litera=%s cota=%d.%02d%% sursa=%s "
              "suma=%d bani tva=%d bani",
              qPrintable(line.value(QStringLiteral("CODTVA")).toString()),
              qPrintable(letter),
              prcX100 / 100, prcX100 % 100,
              (knownLetter && prcOk) ? "ORACLE" : "rezerva-din-cod",
              amountBani, taxBani);

        QJsonObject tax;
        tax[QStringLiteral("taxName")] = QStringLiteral("TVA ") + letter;
        tax[QStringLiteral("taxCode")] = letter;
        tax[QStringLiteral("taxPrc")] = prcX100;
        tax[QStringLiteral("amount")] = amountBani;
        tax[QStringLiteral("taxAmount")] = taxBani;
        tax[QStringLiteral("calcType")] = 1;

        QJsonArray taxes;
        taxes.append(tax);

        QJsonObject item;
        item[QStringLiteral("itemId")] = QStringLiteral("7");
        item[QStringLiteral("itemName")] = fiscalText(line.value(QStringLiteral("CLCBLIUDAT")).toString()).trimmed();
        item[QStringLiteral("itemQty")] = static_cast<int>(qRound(qty * 1000.0));
        item[QStringLiteral("itemPrice")] = toBani(unitPrice);
        item[QStringLiteral("itemAmount")] = amountBani;
        item[QStringLiteral("discount")] = 0;
        item[QStringLiteral("taxes")] = taxes;
        items.append(item);

        // Poate diferi cu un ban de Oracle, intenționat: altfel suma pe linii n-ar egala blocul
        // global.
        if (!taxSummary.contains(letter)) {
            taxSummary.insert(letter, tax);
        } else {
            QJsonObject &acc = taxSummary[letter];
            acc[QStringLiteral("amount")] = acc.value(QStringLiteral("amount")).toInt() + amountBani;
            acc[QStringLiteral("taxAmount")] = acc.value(QStringLiteral("taxAmount")).toInt() + taxBani;
        }
    }

    root[QStringLiteral("items")] = items;

    QJsonArray globalTaxes;
    for (const QJsonObject &t : taxSummary.values())
        globalTaxes.append(t);
    root[QStringLiteral("taxes")] = globalTaxes;

    QJsonObject payment;
    payment[QStringLiteral("type")] = payType;
    payment[QStringLiteral("name")] = paymentName(payType);
    payment[QStringLiteral("amount")] = toBani(total);
    payment[QStringLiteral("change")] = toBani(change);

    QJsonArray payments;
    payments.append(payment);
    root[QStringLiteral("payments")] = payments;

    return root;
}

void SmartOneClient::fiscalSaleAndPrint(int payId,
                                        const QVariantList &lines,
                                        double total,
                                        const QString &payType,
                                        double change,
                                        const QString &employeeName,
                                        bool printOnConflict)
{
    const QJsonObject root = buildSalePayload(payId, lines, total, payType, change, employeeName);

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
                reason = tr("The payment was confirmed, but the fiscal service did not respond when "
                            "issuing the receipt. Do NOT repeat the payment - the receipt must be reissued.");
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

void SmartOneClient::reprintDocument(const QString &documentNumber)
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

void SmartOneClient::sendPrintCheck(const QJsonObject &body, bool allowRetry)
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

        handlePrintResponse(response);
    });
}

void SmartOneClient::handlePrintResponse(const QByteArray &response)
{
    QJsonParseError perr {};
    const QJsonDocument doc = QJsonDocument::fromJson(response, &perr);
    if (perr.error != QJsonParseError::NoError || doc.isNull()) {
        emit fiscalPrintFailed(tr("Invalid response while printing the receipt."));
        return;
    }

    const QJsonObject rootObj = doc.object();
    const QJsonObject dataObj = rootObj.value(QStringLiteral("data")).toObject();

    const int printStatus = dataObj.value(QStringLiteral("printStatus"))
                                .toInt(std::numeric_limits<int>::min());
    const int errorCode = dataObj.value(QStringLiteral("errorCode"))
                              .toInt(rootObj.value(QStringLiteral("errorCode")).toInt(0));
    const QString statusMsg = dataObj.value(QStringLiteral("statusMessage")).toString();
    const QString errorText = dataObj.value(QStringLiteral("errorText")).toString();
    const QString messageStr = rootObj.value(QStringLiteral("message")).toString(
        dataObj.value(QStringLiteral("message")).toString());

    QString reason = statusMsg;
    if (reason.isEmpty())
        reason = errorText;
    if (reason.isEmpty())
        reason = messageStr;

    const bool explicitError = (errorCode > 0)
        || rootObj.value(QStringLiteral("error")).toBool(false)
        || dataObj.value(QStringLiteral("error")).toBool(false)
        || statusMsg.contains(QLatin1String("no paper"), Qt::CaseInsensitive)
        || statusMsg.contains(QLatin1String("fara hartie"), Qt::CaseInsensitive)
        || errorText.contains(QLatin1String("no paper"), Qt::CaseInsensitive)
        || errorText.contains(QLatin1String("fara hartie"), Qt::CaseInsensitive);

    const bool okRoot = rootObj.value(QStringLiteral("ok")).toBool(false)
        || rootObj.value(QStringLiteral("success")).toBool(false);
    const bool okData = dataObj.value(QStringLiteral("ok")).toBool(false)
        || dataObj.value(QStringLiteral("success")).toBool(false)
        || dataObj.value(QStringLiteral("printed")).toBool(false);
    const bool statusOK = (printStatus == 1) || (printStatus == 0);
    const bool messageOK = (messageStr.compare(QLatin1String("OK"), Qt::CaseInsensitive) == 0);
    const bool hasDoc = !dataObj.value(QStringLiteral("document_number")).toString().trimmed().isEmpty();

    if (explicitError) {
        emit fiscalPrintFailed(reason.trimmed().isEmpty()
            ? tr("Printing the receipt failed - check the paper roll.") : reason.trimmed());
        return;
    }

    if (okRoot || okData || statusOK || messageOK || (hasDoc && reason.trimmed().isEmpty())) {
        emit fiscalPrintSuccessful();
        return;
    }

    emit fiscalPrintFailed(reason.trimmed().isEmpty()
        ? tr("Printing the receipt failed - check the paper roll.") : reason.trimmed());
}
