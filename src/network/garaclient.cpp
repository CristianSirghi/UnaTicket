#include "garaclient.h"
#include "applog.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QSettings>
#include <QTimer>
#include <QUrl>
#include <QUrlQuery>
#include <QUuid>

namespace {
// Pe clouddev lista curselor ia ~4 s și locurile ~8 s; lăsăm loc și pentru rețea slabă.
constexpr int kRequestTimeoutMs = 30000;
// ping: răspunsul la „sesiune” vine sub o secundă; mai mult înseamnă rețea care nu merge
constexpr int kPingTimeoutMs = 5000;

// Serverul de test. Producția (serverul gării) se pune din setări.
const char kDefaultServerUrl[] = "https://unisim-soft.com/una_ticket/gara_test.php";
// Aparatul de test, înregistrat în T0COMPUTERS pe casa 97 (clouddev).
const char kDefaultDeviceName[] = "SMARTONE-01";

const char kKeyServer[] = "gara/serverUrl";
const char kKeyDevice[] = "gara/deviceName";
const char kKeyToken[] = "gara/token";
const char kKeyCashier[] = "gara/cashierName";
const char kKeyCashierId[] = "gara/cashierId";
const char kKeyCasa[] = "gara/casa";
}

GaraClient::GaraClient(AppLog *log, QObject *parent)
    : QObject(parent)
    , m_log(log)
    , m_network(new QNetworkAccessManager(this))
{
    QSettings s;
    m_serverUrl = s.value(kKeyServer, QString::fromLatin1(kDefaultServerUrl)).toString();
    m_deviceName = s.value(kKeyDevice, QString::fromLatin1(kDefaultDeviceName)).toString();
    m_token = s.value(kKeyToken).toString();
    m_cashierId = s.value(kKeyCashierId).toInt();
    m_cashierName = s.value(kKeyCashier).toString();
    m_casa = s.value(kKeyCasa).toString();
    if (m_log && m_cashierId > 0)
        m_log->setCashier(m_cashierId);
}

void GaraClient::setServerUrl(const QString &url)
{
    const QString v = url.trimmed();
    if (v == m_serverUrl)
        return;
    m_serverUrl = v;
    QSettings().setValue(kKeyServer, v);
    emit serverUrlChanged();
    // Tokenul e semnat de alt server: nu mai e valid.
    logout();
}

void GaraClient::setDeviceName(const QString &name)
{
    const QString v = name.trimmed();
    if (v == m_deviceName)
        return;
    m_deviceName = v;
    QSettings().setValue(kKeyDevice, v);
    emit deviceNameChanged();
    // Alt aparat = altă casă: casierul se loghează din nou.
    logout();
}

int GaraClient::login(const QString &user, const QString &password)
{
    QVariantMap p;
    p.insert(QStringLiteral("user"), user.trimmed());
    p.insert(QStringLiteral("parola"), password);
    p.insert(QStringLiteral("comp"), m_deviceName);
    return send(QStringLiteral("login"), p, true, kRequestTimeoutMs);
}

void GaraClient::logout()
{
    if (m_token.isEmpty() && m_cashierName.isEmpty())
        return;
    m_token.clear();
    m_cashierId = 0;
    m_cashierName.clear();
    m_casa.clear();
    if (m_log)
        m_log->setCashier(0);
    saveSession();
    emit sessionChanged();
}

int GaraClient::get(const QString &command, const QVariantMap &params)
{
    return send(command, params, false, kRequestTimeoutMs);
}

int GaraClient::post(const QString &command, const QVariantMap &params)
{
    return send(command, params, true, kRequestTimeoutMs);
}

int GaraClient::ping()
{
    return send(QStringLiteral("sesiune"), QVariantMap(), false, kPingTimeoutMs);
}

QString GaraClient::newOpId() const
{
    return QUuid::createUuid().toString(QUuid::WithoutBraces);
}

int GaraClient::send(const QString &command, const QVariantMap &params, bool post, int timeoutMs)
{
    const int requestId = m_nextId++;

    QUrl url(m_serverUrl);
    if (m_serverUrl.isEmpty() || !url.isValid() || url.scheme().isEmpty()) {
        failLater(requestId, tr("The server address is not set. Open Settings."));
        return requestId;
    }

    QUrlQuery query(url);
    query.addQueryItem(QStringLiteral("cmd"), command);
    QUrlQuery body;
    for (auto it = params.constBegin(); it != params.constEnd(); ++it) {
        if (post)
            body.addQueryItem(it.key(), it.value().toString());
        else
            query.addQueryItem(it.key(), it.value().toString());
    }
    url.setQuery(query);

    QNetworkRequest request(url);
    request.setTransferTimeout(timeoutMs);
    if (!m_token.isEmpty())
        request.setRawHeader("X-Token", m_token.toLatin1());

    QNetworkReply *reply = nullptr;
    if (post) {
        request.setHeader(QNetworkRequest::ContentTypeHeader,
                          QStringLiteral("application/x-www-form-urlencoded"));
        // QUrlQuery lasă '+' necodat, iar PHP îl citește ca spațiu (parole cu '+').
        QByteArray data = body.toString(QUrl::FullyEncoded).toUtf8();
        data.replace('+', "%2B");
        reply = m_network->post(request, data);
    } else {
        reply = m_network->get(request);
    }

    connect(reply, &QNetworkReply::finished, this, [this, reply, command, requestId]() {
        reply->deleteLater();
        handleReply(reply, command, requestId);
    });
    return requestId;
}

void GaraClient::handleReply(QNetworkReply *reply, const QString &command, int requestId)
{
    const int http = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    const QByteArray raw = reply->readAll();

    QJsonParseError parseError;
    const QJsonDocument doc = QJsonDocument::fromJson(raw, &parseError);
    const QJsonObject obj = doc.object();

    // Fără răspuns JSON: rețea, timeout sau pagină de eroare a serverului web.
    if (parseError.error != QJsonParseError::NoError || !doc.isObject()) {
        QString message;
        if (reply->error() == QNetworkReply::OperationCanceledError
            || reply->error() == QNetworkReply::TimeoutError)
            message = tr("The server did not answer in time. Try again.");
        else if (reply->error() != QNetworkReply::NoError && http == 0)
            message = tr("No connection to the server. Check the Internet.");
        else
            message = tr("Unexpected answer from the server (HTTP %1).").arg(http);
        if (m_log)
            m_log->event(QStringLiteral("GARA"), QStringLiteral("%1 esuat: http %2, %3")
                                                     .arg(command).arg(http).arg(reply->errorString()));
        // Nu se știe ce a făcut serverul: la vânzare aplicația întreabă după op_id.
        QVariantMap info;
        info.insert(QStringLiteral("fara_raspuns"), true);
        emit replied(requestId, false, info, message);
        return;
    }

    if (!obj.value(QStringLiteral("ok")).toBool()) {
        const QString message = obj.value(QStringLiteral("mesaj")).toString(tr("Server error."));
        if (m_log)
            m_log->event(QStringLiteral("GARA"), QStringLiteral("%1: %2 (cod %3, http %4)")
                                                     .arg(command, message)
                                                     .arg(obj.value(QStringLiteral("cod")).toInt())
                                                     .arg(http));
        // 401 la orice în afară de logare = sesiune expirată sau semnată de alt server.
        if (http == 401 && command != QLatin1String("login") && !m_token.isEmpty()) {
            m_token.clear();
            saveSession();
            emit sessionChanged();
            emit sessionExpired(message);
        }
        emit replied(requestId, false, obj.toVariantMap(), message);
        return;
    }

    if (command == QLatin1String("login")) {
        m_token = obj.value(QStringLiteral("token")).toString();
        const QJsonObject casier = obj.value(QStringLiteral("casier")).toObject();
        m_cashierId = casier.value(QStringLiteral("id")).toInt();
        m_cashierName = casier.value(QStringLiteral("nume")).toString();
        m_casa = obj.value(QStringLiteral("casa")).toString();
        saveSession();
        if (m_log)
            m_log->setCashier(m_cashierId);
        emit sessionChanged();
    }

    // Un server mai vechi nu trimite câmpul: rămâne ce se știa.
    if (obj.contains(QStringLiteral("registru"))) {
        const QJsonObject registru = obj.value(QStringLiteral("registru")).toObject();
        emit registryReceived(registru.value(QStringLiteral("client")).toString(),
                              registru.value(QStringLiteral("blocheaza")).toBool());
    }

    emit replied(requestId, true, obj.toVariantMap(), QString());
}

void GaraClient::failLater(int requestId, const QString &message)
{
    // Ca și răspunsurile din rețea: după ce pagina a apucat să rețină id-ul.
    QTimer::singleShot(0, this, [this, requestId, message]() {
        emit replied(requestId, false, QVariant(), message);
    });
}

void GaraClient::saveSession()
{
    QSettings s;
    s.setValue(kKeyToken, m_token);
    s.setValue(kKeyCashier, m_cashierName);
    s.setValue(kKeyCashierId, m_cashierId);
    s.setValue(kKeyCasa, m_casa);
}
