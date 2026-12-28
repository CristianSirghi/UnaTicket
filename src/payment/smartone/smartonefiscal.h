#ifndef SMARTONEFISCAL_H
#define SMARTONEFISCAL_H

#include <QObject>
#include <QString>

#include <functional>

#include "fiscalreceipt.h"

class QNetworkAccessManager;
class QJsonObject;

// Bridge-ul fiscal SmartOne de pe terminal (127.0.0.1:8080): tura, emiterea bonului, tipărirea.
// Doar transportul HTTP; corpul bonului e în FiscalPayload, citirea răspunsurilor în
// SmartOneResponse, iar regulile vânzării (când, de câte ori) în FiscalController.
class SmartOneFiscal : public QObject
{
    Q_OBJECT

public:
    explicit SmartOneFiscal(QObject *parent = nullptr);

    void probeFiscalService();

    // Deschide tura fiscală pe numele casierului, dacă e închisă, apoi cheamă onReady.
    // Dacă serviciul fiscal tocmai repornește, îl așteaptă până la ~2 minute.
    void ensureShiftOpen(const QString &employeeName, const std::function<void()> &onReady);

    // resend: același docNumber a mai fost trimis pentru aceeași vânzare. Atunci 409 = bonul
    // nostru există deja și se tipărește; altfel numărul e al altui bon și cererea e refuzată.
    void fiscalSaleAndPrint(const FiscalReceipt &receipt, bool resend);

    void reprintDocument(const QString &documentNumber);

signals:
    void fiscalDocumentCommitted(const QString &documentNumber);
    // Bonul nostru există, dar aparatul nu i-a spus numărul: nu se poate tipări de aici.
    void fiscalDocumentUnknown();
    void fiscalPrintSuccessful();
    void fiscalPrintFailed(const QString &reason);

    void fiscalSaleNotSent(const QString &reason);
    // Aparatul a răspuns că nu emite bonul (de ex. „Invalid docNumber”).
    void fiscalSaleRejected(const QString &reason);

    void fiscalServiceProbed(bool available);

private:
    void checkShift(const QString &employeeName, const std::function<void()> &onReady, int attempt);
    void openShift(const QString &employeeName, const std::function<void()> &onOpened);
    void sendPrintCheck(const QJsonObject &body, bool allowRetry);

    QNetworkAccessManager *m_network = nullptr;
    bool m_fiscalProbeInFlight = false;
};

#endif // SMARTONEFISCAL_H
