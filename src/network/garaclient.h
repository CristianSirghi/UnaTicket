#ifndef GARACLIENT_H
#define GARACLIENT_H

#include <QObject>
#include <QString>
#include <QVariant>

class AppLog;
class QNetworkAccessManager;
class QNetworkReply;

// Vorbește cu stratul PHP (php/oracle_gara.php) prin HTTPS. Android nu se conectează
// niciodată direct la Oracle: parola bazei stă doar pe server.
//
// Fiecare cerere are un id; răspunsul vine prin replied(id, ...), ca o pagină să-și
// recunoască răspunsul și să-l ignore pe al alteia.
class GaraClient : public QObject
{
    Q_OBJECT
    // Adresa completă a fișierului de configurare al mediului, ex.
    // https://unisim-soft.com/una_ticket/gara_test.php
    Q_PROPERTY(QString serverUrl READ serverUrl WRITE setServerUrl NOTIFY serverUrlChanged)
    // Numele aparatului din T0COMPUTERS (COMPUTER). De el depind casa și textul biletului.
    Q_PROPERTY(QString deviceName READ deviceName WRITE setDeviceName NOTIFY deviceNameChanged)
    Q_PROPERTY(bool loggedIn READ loggedIn NOTIFY sessionChanged)
    Q_PROPERTY(QString cashierName READ cashierName NOTIFY sessionChanged)
    Q_PROPERTY(QString casa READ casa NOTIFY sessionChanged)

public:
    explicit GaraClient(AppLog *log, QObject *parent = nullptr);

    QString serverUrl() const { return m_serverUrl; }
    void setServerUrl(const QString &url);
    QString deviceName() const { return m_deviceName; }
    void setDeviceName(const QString &name);
    bool loggedIn() const { return !m_token.isEmpty(); }
    int cashierId() const { return m_cashierId; }
    QString cashierName() const { return m_cashierName; }
    QString casa() const { return m_casa; }

    // Logarea casierului. Răspunsul vine prin replied; la succes se schimbă și sesiunea.
    Q_INVOKABLE int login(const QString &user, const QString &password);
    Q_INVOKABLE void logout();

    // GET pe o comandă (destinatii, curse, locuri, inlesniri, sesiune, diag).
    Q_INVOKABLE int get(const QString &command, const QVariantMap &params = QVariantMap());
    // POST (vanzare_calcul, vanzare, vanzare_tiparit, ...).
    Q_INVOKABLE int post(const QString &command, const QVariantMap &params = QVariantMap());
    // Serverul răspunde acum? „sesiune”, cu așteptare scurtă: înainte de plata cu cardul, ca
    // banii să nu se ia când vânzarea n-ar avea cum să ajungă la server.
    Q_INVOKABLE int ping();
    // Id nou pentru o operație care scrie în bază (vânzare): serverul nu o face de două ori.
    Q_INVOKABLE QString newOpId() const;

signals:
    void serverUrlChanged();
    void deviceNameChanged();
    void sessionChanged();
    // ok=false: message e textul de arătat casierului; data are și câmpurile în plus
    // ale erorii (ex. netiparit, reincarca), când serverul le-a trimis.
    void replied(int requestId, bool ok, const QVariant &data, const QString &message);
    // Tokenul a expirat sau nu mai e valid: aplicația trebuie să ceară din nou logarea.
    void sessionExpired(const QString &message);
    // Clientul din registrul de licențe, pus pe server (gol = aparatul nu se verifică).
    void registryReceived(const QString &client, bool enforce);

private:
    int send(const QString &command, const QVariantMap &params, bool post, int timeoutMs);
    void handleReply(QNetworkReply *reply, const QString &command, int requestId);
    void failLater(int requestId, const QString &message);
    void saveSession();

    AppLog *m_log = nullptr;
    QNetworkAccessManager *m_network = nullptr;
    QString m_serverUrl;
    QString m_deviceName;
    QString m_token;
    int m_cashierId = 0;
    QString m_cashierName;
    QString m_casa;
    int m_nextId = 1;
};

#endif // GARACLIENT_H
