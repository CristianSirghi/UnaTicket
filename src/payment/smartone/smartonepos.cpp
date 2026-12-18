#include "smartonepos.h"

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

const int kCardCheckTimeoutMs = 5000;
const int kProbeTimeoutMs = 3000;

} // namespace

SmartOnePos::SmartOnePos(QObject *parent)
    : QObject(parent)
    , m_network(new QNetworkAccessManager(this))
{
}

void SmartOnePos::probe()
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
        const bool missing = SmartOneResponse::serviceMissing(reply);
        reply->deleteLater();
        m_posProbeInFlight = false;
        emit posServiceProbed(!missing);
    });
}

void SmartOnePos::startCardPayment(int payId, double amount)
{
    QNetworkRequest req { QUrl(QString(kPosBase) + "/sale") };
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));

    QJsonObject body;
    body[QStringLiteral("pay_id")] = payId;
    body[QStringLiteral("currency_name")] = QStringLiteral("MDL");
    body[QStringLiteral("amount")] = FiscalPayload::toBani(amount);
    // Trebuie să fie identic cu `package` din AndroidManifest.xml.
    body[QStringLiteral("package_name")] = QStringLiteral("md.una.unaticket");

    // Fără termen, intenționat: o expirare ar raporta "n-a plecat" cât banca poate debita cardul.
    QNetworkReply *reply = m_network->post(req, QJsonDocument(body).toJson(QJsonDocument::Compact));

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        const bool ok = (reply->error() == QNetworkReply::NoError);
        const bool missing = SmartOneResponse::serviceMissing(reply);
        const QString detail = ok ? QString::fromUtf8(reply->readAll()) : reply->errorString();
        reply->deleteLater();

        if (ok || missing)
            emit posServiceProbed(ok);

        emit cardSaleDispatched(ok, detail);
    });
}

void SmartOnePos::checkCardPayment(int payId)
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
