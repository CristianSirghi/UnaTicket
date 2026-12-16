#ifndef SMARTONECLIENT_H
#define SMARTONECLIENT_H

#include <QJsonObject>
#include <QObject>
#include <QVariantList>

#include <functional>

class QNetworkAccessManager;

// :8080 fiscal, :8888 POS card (bridge-uri doar pe loopback); imprimanta nefiscală prin JNI.
class SmartOneClient : public QObject
{
    Q_OBJECT

public:
    explicit SmartOneClient(QObject *parent = nullptr);

    Q_INVOKABLE void probeFiscalService();

    Q_INVOKABLE void probePosService();

    void ensureShiftOpen(const std::function<void()> &onReady);

    void startCardPayment(int payId, double amount);
    void checkCardPayment(int payId);

    // printOnConflict la 409: true = plată normală, mergem la tipărire; false = recuperare, se
    // emite fiscalDocumentAlreadyExists.
    void fiscalSaleAndPrint(int payId,
                            const QVariantList &lines,
                            double total,
                            const QString &payType,
                            double change,
                            const QString &employeeName,
                            bool printOnConflict = true);

    void reprintDocument(const QString &documentNumber);

    static QJsonObject buildSalePayload(int payId,
                                        const QVariantList &lines,
                                        double total,
                                        const QString &payType,
                                        double change,
                                        const QString &employeeName);

    static QString fiscalText(const QString &text);

    QString lastDocumentNumber() const { return m_lastDocumentNumber; }

signals:
    // confirmed = aprobată, declined = refuz definitiv (fără retry), notReady = POS-ul încă
    // procesează.
    void cardCheckConfirmed(const QJsonObject &data);
    void cardCheckDeclined(const QString &reason);
    void cardCheckNotReady();
    void cardSaleDispatched(bool success, const QString &response);

    void fiscalDocumentCommitted(const QString &documentNumber);
    void fiscalDocumentAlreadyExists(const QString &documentNumber);
    void fiscalPrintSuccessful();
    void fiscalPrintFailed(const QString &reason);

    void fiscalSaleNotSent(const QString &reason);

    void fiscalServiceProbed(bool available);
    void posServiceProbed(bool available);

private:
    void openShift(const std::function<void()> &onOpened);
    void sendPrintCheck(const QJsonObject &body, bool allowRetry);
    void handlePrintResponse(const QByteArray &response);

    QNetworkAccessManager *m_network = nullptr;
    QString m_lastDocumentNumber;
    bool m_fiscalProbeInFlight = false;
    bool m_posProbeInFlight = false;
};

#endif // SMARTONECLIENT_H
