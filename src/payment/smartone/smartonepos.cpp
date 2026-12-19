#include "smartonepos.h"

#include <QCoreApplication>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QTimer>
#include <QUrl>

#include "fiscalreceipt.h"
#include "smartoneresponse.h"

namespace {

const char *kPosBase = "http://127.0.0.1:8888";
// Trebuie să fie identic cu `package` din AndroidManifest.xml: Payment Core ne readuce în față.
const char *kPackage = "md.una.unaticket";

const int kShortTimeoutMs = 5000;

// Codurile Payment Core (Error Handling).
const int kNotFound = -15;
const int kDeclined = -20;
const int kCancelledByUser = -21;
const int kCardTimeout = -54;

QNetworkRequest jsonRequest(const QString &route)
{
    QNetworkRequest req { QUrl(QString(kPosBase) + route) };
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    return req;
}

void abortAfter(QNetworkReply *reply, int ms)
{
    QTimer::singleShot(ms, reply, [reply]() {
        if (reply->isRunning())
            reply->abort();
    });
}

// Mesajul pentru casier al unei operații eșuate: întâi codurile cunoscute, apoi textul ei.
QString failureText(int code, const QJsonObject &envelope)
{
    if (code == kCancelledByUser)
        return QCoreApplication::translate("SmartOnePos", "The payment was cancelled on the terminal.");
    if (code == kDeclined)
        return QCoreApplication::translate("SmartOnePos", "The card was declined.");
    if (code == kCardTimeout)
        return QCoreApplication::translate("SmartOnePos", "The card was not presented in time.");
    const QString message = envelope.value(QStringLiteral("message")).toString().trimmed();
    if (!message.isEmpty())
        return message;
    // Fără mesaj, Payment Core dă doar un cod tehnic în data.error (văzut: READ_CARD_FAILED, cod -3).
    const QString error = envelope.value(QStringLiteral("data")).toObject()
                              .value(QStringLiteral("error")).toString().trimmed();
    if (error == QLatin1String("READ_CARD_FAILED"))
        return QCoreApplication::translate("SmartOnePos", "The card could not be read.");
    if (error.isEmpty())
        return QCoreApplication::translate("SmartOnePos", "The card payment failed.");
    return QCoreApplication::translate("SmartOnePos", "The card payment failed (%1).").arg(error);
}

} // namespace

SmartOnePos::SmartOnePos(QObject *parent)
    : QObject(parent)
    , m_network(new QNetworkAccessManager(this))
{
}

void SmartOnePos::startSale(const QString &payId, double amount)
{
    post(QStringLiteral("/sale"), payId, amount, QString());
}

void SmartOnePos::startCancel(const QString &payId, double amount, const QString &rrn)
{
    post(QStringLiteral("/cancel"), payId, amount, rrn);
}

void SmartOnePos::post(const QString &route, const QString &payId, double amount, const QString &rrn)
{
    QJsonObject body;
    body[QStringLiteral("pay_id")] = payId;
    body[QStringLiteral("currency_name")] = QStringLiteral("MDL");
    body[QStringLiteral("amount")] = FiscalPayload::toBani(amount);
    body[QStringLiteral("package_name")] = QString::fromLatin1(kPackage);
    if (!rrn.isEmpty())
        body[QStringLiteral("rrn")] = rrn;

    // Fără termen, intenționat: o expirare ar spune „n-a plecat” cât banca poate debita cardul.
    // Adevărul îl spune oricum /check.
    QNetworkReply *reply = m_network->post(jsonRequest(route),
                                           QJsonDocument(body).toJson(QJsonDocument::Compact));

    connect(reply, &QNetworkReply::finished, this, [this, reply, payId, route]() {
        reply->deleteLater();
        if (SmartOneResponse::serviceMissing(reply)) {
            qWarning("[Card] %s %s: Payment Core nu raspunde (%s)", qPrintable(route),
                     qPrintable(payId), qPrintable(reply->errorString()));
            emit dispatched(payId, false, QCoreApplication::translate("SmartOnePos", "The card app does not respond on this terminal."));
            return;
        }
        const QByteArray raw = reply->readAll();
        const QJsonObject obj = QJsonDocument::fromJson(raw).object();
        QString message;
        if (obj.value(QStringLiteral("status")).toString() == QLatin1String("error"))
            message = failureText(obj.value(QStringLiteral("code")).toInt(), obj);
        else if (obj.isEmpty() && reply->error() != QNetworkReply::NoError)
            message = reply->errorString();
        qInfo("[Card] %s %s: %s", qPrintable(route), qPrintable(payId), raw.left(300).constData());
        emit dispatched(payId, true, message);
    });
}

void SmartOnePos::abort(const QString &payId)
{
    QJsonObject body;
    body[QStringLiteral("pay_id")] = payId;
    QNetworkReply *reply = m_network->post(jsonRequest(QStringLiteral("/abort")),
                                           QJsonDocument(body).toJson(QJsonDocument::Compact));
    abortAfter(reply, kShortTimeoutMs);
    connect(reply, &QNetworkReply::finished, this, [reply, payId]() {
        reply->deleteLater();
        qInfo("[Card] /abort %s: %s", qPrintable(payId), reply->readAll().left(300).constData());
    });
}

void SmartOnePos::check(const QString &payId)
{
    QJsonObject body;
    body[QStringLiteral("pay_id")] = payId;
    body[QStringLiteral("no_print_data")] = true;
    QNetworkReply *reply = m_network->post(jsonRequest(QStringLiteral("/check")),
                                           QJsonDocument(body).toJson(QJsonDocument::Compact));
    abortAfter(reply, kShortTimeoutMs);

    connect(reply, &QNetworkReply::finished, this, [this, reply, payId]() {
        reply->deleteLater();
        const QJsonObject obj = QJsonDocument::fromJson(reply->readAll()).object();
        if (obj.isEmpty()) {
            // fără răspuns citibil (timeout, rețea): starea plății e necunoscută, se întreabă iar
            emit checkPending(payId);
            return;
        }

        const QString status = obj.value(QStringLiteral("status")).toString();
        const QJsonObject data = obj.value(QStringLiteral("data")).toObject();
        const QString txn = data.value(QStringLiteral("status")).toString().toUpper();
        const int code = obj.value(QStringLiteral("code")).toInt();

        if (status == QLatin1String("success") && txn == QLatin1String("APPROVED")) {
            emit checkApproved(payId, data);
        } else if (txn == QLatin1String("ERROR") || txn == QLatin1String("REVERSED")) {
            emit checkFailed(payId, failureText(code, obj));
        } else if (status == QLatin1String("error") && code == kNotFound && data.isEmpty()) {
            emit checkNotFound(payId);
        } else {
            // în lucru (succes fără date), sau o eroare fără tranzacție: banii pot fi luați,
            // deci nu se trage nicio concluzie; se întreabă din nou
            emit checkPending(payId);
        }
    });
}
