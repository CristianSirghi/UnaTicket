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

    // printOnConflict la 409: true = vânzare în curs, mergem la tipărire; false = recuperare,
    // se emite fiscalDocumentAlreadyExists.
    void fiscalSaleAndPrint(const FiscalReceipt &receipt, bool printOnConflict = true);

    void reprintDocument(const QString &documentNumber);

    QString lastDocumentNumber() const { return m_lastDocumentNumber; }

signals:
    void fiscalDocumentCommitted(const QString &documentNumber);
    void fiscalDocumentAlreadyExists(const QString &documentNumber);
    void fiscalPrintSuccessful();
    void fiscalPrintFailed(const QString &reason);

    void fiscalSaleNotSent(const QString &reason);

    void fiscalServiceProbed(bool available);

private:
    void checkShift(const QString &employeeName, const std::function<void()> &onReady, int attempt);
    void openShift(const QString &employeeName, const std::function<void()> &onOpened);
    void sendPrintCheck(const QJsonObject &body, bool allowRetry);

    QNetworkAccessManager *m_network = nullptr;
    QString m_lastDocumentNumber;
    bool m_fiscalProbeInFlight = false;
};

#endif // SMARTONEFISCAL_H
