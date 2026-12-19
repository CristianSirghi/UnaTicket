#ifndef SMARTONEPOS_H
#define SMARTONEPOS_H

#include <QJsonObject>
#include <QObject>
#include <QString>

class QNetworkAccessManager;

// Payment Core, aplicația SmartOne de carduri de pe terminal (127.0.0.1:8888). Documentația:
// docs.smartoneclub.com → RETAIL → POS APPLICATIONS → CORES → PAYMENT CORE.
//
// /sale și /cancel doar pornesc operația: Payment Core trece în față cu ecranul ei (cardul,
// PIN-ul), apoi ne readuce după package_name. Rezultatul îl spune doar /check, după pay_id:
// fără `data` = încă în lucru, data.status APPROVED = reușită, ERROR / REVERSED = eșuată.
// pay_id e cheia de idempotență: fiecare operație nouă (plată, anulare) are altul.
class SmartOnePos : public QObject
{
    Q_OBJECT

public:
    explicit SmartOnePos(QObject *parent = nullptr);

    void startSale(const QString &payId, double amount);
    // Anularea unei plăți aprobate (în aceeași zi, înainte de închiderea turei), după RRN.
    void startCancel(const QString &payId, double amount, const QString &rrn);
    // Oprește operația în lucru (clientul n-a apropiat încă cardul); rezultatul tot din /check.
    void abort(const QString &payId);
    void check(const QString &payId);

signals:
    // Cererea /sale sau /cancel s-a încheiat. reached = Payment Core a primit-o; altfel nu
    // s-a luat nimic (serviciul lipsește). message = ce a spus, dacă a refuzat pe loc.
    void dispatched(const QString &payId, bool reached, const QString &message);

    void checkPending(const QString &payId);
    void checkApproved(const QString &payId, const QJsonObject &data);
    void checkFailed(const QString &payId, const QString &message);
    // Payment Core nu știe de pay_id (-15): operația n-a ajuns la ea.
    void checkNotFound(const QString &payId);

private:
    void post(const QString &route, const QString &payId, double amount, const QString &rrn);

    QNetworkAccessManager *m_network = nullptr;
};

#endif // SMARTONEPOS_H
