#include "licenseguard.h"

#include "appversion.h"
#include "deviceid.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QSettings>
#include <QStringList>
#include <QTimer>
#include <QUrl>
#include <QtDebug>

const char *LicenseGuard::kUrl = "https://api.unisim-soft.com/licenses/config.php";

namespace {

const char kProduct[] = "UNATICKET";

constexpr int kTickMs = 5 * 60 * 1000;
// Cât aplicația stă deschisă fără vânzări. Mai des ar umple jurnalul registrului, comun cu
// celelalte aplicații.
constexpr qint64 kOkValidSecs = 15 * 60;
constexpr qint64 kSoonGapMs = 10 * 1000;
constexpr int kFirstCheckMs = 5000;
constexpr int kRequestTimeoutMs = 30000;

// Nume neutre: setările unui aparat se pot citi.
const char kKeyClient[] = "term/client";
const char kKeyEnforce[] = "term/mode";
const char kKeyOkAt[] = "term/okAt";
const char kKeyStopFor[] = "term/stopFor";

// Doar aceste răspunsuri opresc; orice altceva (ERROR, INVALID_INPUT, cod nou) e trecător.
bool isDenial(const QString &result)
{
    static const QStringList denials = {
        QStringLiteral("DEVICE_BLOCKED"),
        QStringLiteral("DEVICE_LIMIT_EXCEEDED"),
        QStringLiteral("LICENSE_NOT_FOUND"),
        QStringLiteral("NO_ACTIVE_LICENSE"),
        QStringLiteral("LICENSE_INACTIVE"),
        QStringLiteral("LICENSE_EXPIRED"),
        QStringLiteral("LICENSE_SUSPENDED"),
        QStringLiteral("CLIENT_INACTIVE"),
        QStringLiteral("PRODUCT_INACTIVE"),
        QStringLiteral("MODULE_INACTIVE"),
        QStringLiteral("DENIED"),
    };
    return denials.contains(result.trimmed().toUpper());
}

} // namespace

LicenseGuard::LicenseGuard(QObject *parent)
    : QObject(parent)
    , m_network(new QNetworkAccessManager(this))
    , m_timer(new QTimer(this))
{
    const QSettings s;
    m_client = s.value(kKeyClient).toString();
    m_enforce = s.value(kKeyEnforce, false).toBool();
    m_lastOk = s.value(kKeyOkAt).toDateTime();
    m_deniedClient = s.value(kKeyStopFor).toString();

    m_timer->setInterval(kTickMs);
    connect(m_timer, &QTimer::timeout, this, &LicenseGuard::onTick);
    m_timer->start();

    // La fiecare pornire, altfel o oprire ar ajunge la aparat abia peste o zi.
    QTimer::singleShot(kFirstCheckMs, this, &LicenseGuard::checkNow);
}

bool LicenseGuard::blocked() const
{
    return m_enforce && !m_client.isEmpty() && m_deniedClient == m_client;
}

QString LicenseGuard::deviceId() const
{
    return deviceIdText();
}

void LicenseGuard::configure(const QString &client, bool enforce)
{
    const QString code = client.trimmed();
    if (code == m_client && enforce == m_enforce)
        return;

    const bool wasBlocked = blocked();
    const bool newClient = code != m_client;
    m_client = code;
    m_enforce = enforce;
    QSettings s;
    s.setValue(kKeyClient, m_client);
    s.setValue(kKeyEnforce, m_enforce);
    if (blocked() != wasBlocked)
        emit blockedChanged();
    if (newClient)
        checkNow();
}

void LicenseGuard::setUserId(int userId)
{
    // Registrul refuză user_id <= 0; 1 = nu s-a logat încă nimeni.
    m_userId = userId > 0 ? userId : 1;
}

void LicenseGuard::checkNow()
{
    if (!m_client.isEmpty() && !m_reply)
        send();
}

void LicenseGuard::checkSoon()
{
    if (!m_sinceSent.isValid() || m_sinceSent.elapsed() >= kSoonGapMs)
        checkNow();
}

void LicenseGuard::onTick()
{
    // Un aparat oprit întreabă des, ca repornirea să ajungă repede.
    const qint64 age = m_lastOk.isValid() ? m_lastOk.secsTo(QDateTime::currentDateTimeUtc()) : -1;
    // Vârstă negativă = ceasul a fost dat înapoi.
    if (!m_deniedClient.isEmpty() || age < 0 || age >= kOkValidSecs)
        checkNow();
}

void LicenseGuard::send()
{
    QJsonObject body;
    body.insert(QStringLiteral("client_code"), m_client);
    body.insert(QStringLiteral("product_code"), QString::fromLatin1(kProduct));
    body.insert(QStringLiteral("user_id"), m_userId);
#ifdef Q_OS_ANDROID
    body.insert(QStringLiteral("platform"), QStringLiteral("MOBILE"));
#else
    body.insert(QStringLiteral("platform"), QStringLiteral("DESKTOP"));
#endif
    body.insert(QStringLiteral("device_uid"), deviceIdText());
    // Numele din T0COMPUTERS: așa se vede în registru care terminal este.
    body.insert(QStringLiteral("device_name"), m_deviceName);
    body.insert(QStringLiteral("app_version"), appVersionText());

    QNetworkRequest request(QUrl(QString::fromLatin1(kUrl)));
    request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    request.setTransferTimeout(kRequestTimeoutMs);

    QNetworkReply *reply = m_network->post(request, QJsonDocument(body).toJson(QJsonDocument::Compact));
    m_reply = reply;
    m_sinceSent.start();
    const QString sentFor = m_client;
    connect(reply, &QNetworkReply::finished, this, [this, reply, sentFor]() {
        reply->setProperty("client", sentFor);
        onReply(reply);
    });
    emit checkingChanged();
}

LicenseGuard::Verdict LicenseGuard::classify(const QByteArray &body, QString *resultOut)
{
    const QJsonDocument doc = QJsonDocument::fromJson(body);
    if (!doc.isObject())
        return Verdict::Transient;

    const QJsonObject obj = doc.object();
    const QString result = obj.value(QStringLiteral("result")).toString();
    if (resultOut)
        *resultOut = result;
    if (obj.value(QStringLiteral("allow")).toBool(false))
        return Verdict::Allow;
    return isDenial(result) ? Verdict::Deny : Verdict::Transient;
}

void LicenseGuard::onReply(QNetworkReply *reply)
{
    reply->deleteLater();
    m_reply = nullptr;

    const QString sentFor = reply->property("client").toString();
    if (sentFor != m_client) {
        // Clientul s-a schimbat între timp: răspunsul e al celui vechi, se întreabă din nou.
        emit checkingChanged();
        checkNow();
        return;
    }

    QString result;
    switch (classify(reply->readAll(), &result)) {
    case Verdict::Allow:
        m_lastOk = QDateTime::currentDateTimeUtc();
        QSettings().setValue(kKeyOkAt, m_lastOk);
        setDenied(QString());
        break;
    case Verdict::Deny:
        qWarning() << "[term] stop:" << result;
        setDenied(sentFor);
        break;
    case Verdict::Transient:
        qWarning() << "[term] check failed, retry later:" << reply->errorString() << result;
        break;
    }
    emit checkingChanged();
}

void LicenseGuard::setDenied(const QString &client)
{
    if (m_deniedClient == client)
        return;
    const bool wasBlocked = blocked();
    m_deniedClient = client;
    QSettings().setValue(kKeyStopFor, client);
    if (blocked() != wasBlocked)
        emit blockedChanged();
}
