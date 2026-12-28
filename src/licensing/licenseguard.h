#pragma once

#include <QByteArray>
#include <QDateTime>
#include <QElapsedTimer>
#include <QObject>
#include <QString>

class QNetworkAccessManager;
class QNetworkReply;
class QTimer;

// Verificarea aparatului în registrul central de licențe Unisim (același ca la UnaWaiter; ghidul:
// UnaWaiter/docs/licentiere). Clientul îl spune serverul gării (configure): cât timp e gol, nu se
// întreabă nimic. Oprește doar un „nu” explicit, ținut minte până la următorul „da”; fără internet
// sau la o eroare a registrului aplicația merge mai departe.
class LicenseGuard : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool blocked READ blocked NOTIFY blockedChanged)
    Q_PROPERTY(bool checking READ checking NOTIFY checkingChanged)
    Q_PROPERTY(QString deviceId READ deviceId CONSTANT)

public:
    enum class Verdict { Allow, Deny, Transient };

    explicit LicenseGuard(QObject *parent = nullptr);

    bool blocked() const;
    bool checking() const { return m_reply != nullptr; }
    QString deviceId() const;

    // enforce=false: aparatul doar se numără, un „nu” nu oprește aplicația.
    void configure(const QString &client, bool enforce);
    void setUserId(int userId);
    void setDeviceName(const QString &name) { m_deviceName = name; }

    Q_INVOKABLE void checkNow();
    // La începutul unei vânzări și la revenirea în aplicație: o oprire se vede pe loc, nu abia la
    // verificarea următoare. Cererile foarte dese se sar.
    Q_INVOKABLE void checkSoon();

    static Verdict classify(const QByteArray &body, QString *resultOut = nullptr);

    static const char *kUrl;

signals:
    void blockedChanged();
    void checkingChanged();

private:
    void onTick();
    void send();
    void onReply(QNetworkReply *reply);
    void setDenied(const QString &client);

    QNetworkAccessManager *m_network;
    QTimer *m_timer;
    QNetworkReply *m_reply = nullptr;

    QString m_client;
    bool m_enforce = false;
    int m_userId = 1;
    QString m_deviceName;

    QElapsedTimer m_sinceSent;
    QDateTime m_lastOk;
    QString m_deniedClient;
};
