#ifndef SMARTONEPOS_H
#define SMARTONEPOS_H

#include <QJsonObject>
#include <QObject>
#include <QString>

class QNetworkAccessManager;

// Aplicația băncii de pe terminal (127.0.0.1:8888): plata cu cardul. Adusă din UnaWaiter,
// încă nefolosită: plata cu cardul vine într-un pas separat (anularea pe terminal când baza
// refuză vânzarea, ghid Gara 6.1).
class SmartOnePos : public QObject
{
    Q_OBJECT

public:
    explicit SmartOnePos(QObject *parent = nullptr);

    void probe();

    void startCardPayment(int payId, double amount);
    void checkCardPayment(int payId);

signals:
    // confirmed = aprobată, declined = refuz definitiv (fără retry), notReady = POS-ul încă
    // procesează.
    void cardCheckConfirmed(const QJsonObject &data);
    void cardCheckDeclined(const QString &reason);
    void cardCheckNotReady();
    void cardSaleDispatched(bool success, const QString &response);

    void posServiceProbed(bool available);

private:
    QNetworkAccessManager *m_network = nullptr;
    bool m_posProbeInFlight = false;
};

#endif // SMARTONEPOS_H
