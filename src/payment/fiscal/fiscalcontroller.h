#ifndef FISCALCONTROLLER_H
#define FISCALCONTROLLER_H

#include <QObject>
#include <QString>
#include <QVariantMap>

#include "pendingfiscalstore.h"

class SmartOneFiscal;
class SmartOnePrinter;

// Bonul fiscal al unei vânzări de bilete, expus în QML ca `fiscal`.
//
// Ordinea e cea din ghidul Gara (6.1), invers față de UnaWaiter: întâi COMMIT în bază (locul
// poate fi luat între timp, iar un bon fără vânzare ar cere un bon de retur), abia apoi bonul.
// Deci din clipa în care începe bonul, vânzarea există: bonul trebuie dus la capăt oricând,
// chiar și după ce aplicația a fost omorâtă. De aceea pending_fiscal.json se scrie înainte de
// serviciul fiscal și se șterge într-un singur loc (settle), după confirmarea tipăririi. Un bon
// găsit deja emis la reluare (409) se tipărește: tipărirea se cere abia după ce numărul lui e pe
// disc, deci fără număr pe disc nu a fost cerută niciodată.
//
// O vânzare nouă e oprită cât timp există un bon neterminat (ready = false), ca la biletul
// netipărit.
class FiscalController : public QObject
{
    Q_OBJECT
    // Pe terminalul SmartOne bonul e obligatoriu. Pe alt aparat (PC, telefon) nu există
    // serviciul fiscal: se vinde fără bon, ca până acum, doar pentru teste.
    Q_PROPERTY(bool required READ required NOTIFY availabilityChanged)
    Q_PROPERTY(bool serviceAvailable READ serviceAvailable NOTIFY availabilityChanged)
    Q_PROPERTY(bool ready READ ready NOTIFY availabilityChanged)
    // De ce nu se poate vinde acum; gol când ready.
    Q_PROPERTY(QString blockReason READ blockReason NOTIFY availabilityChanged)

    // idle, issuing (emite), printing (tipărește bonul), done, failed
    Q_PROPERTY(QString state READ state NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(bool hasPending READ hasPending NOTIFY stateChanged)
    Q_PROPERTY(int pendingSaleId READ pendingSaleId NOTIFY stateChanged)
    Q_PROPERTY(QString documentNumber READ documentNumber NOTIFY stateChanged)

    // Setările bonului (Setări → Terminal fiscal), în FiscalSettings.
    Q_PROPERTY(QString taxLetter READ taxLetter WRITE setTaxLetter NOTIFY settingsChanged)
    Q_PROPERTY(QString department READ department WRITE setDepartment NOTIFY settingsChanged)
    Q_PROPERTY(int nextDocNumber READ nextDocNumber WRITE setNextDocNumber NOTIFY settingsChanged)
    // De când se știe sigur dacă o vânzare are bon (istoricul arată „fără bon” doar de atunci).
    Q_PROPERTY(double trackedSince READ trackedSince CONSTANT)

public:
    FiscalController(SmartOneFiscal *client, SmartOnePrinter *printer, QObject *parent = nullptr);

    bool required() const;
    bool serviceAvailable() const { return m_service == Available; }
    bool ready() const { return blockReason().isEmpty(); }
    QString blockReason() const;

    QString state() const { return m_state; }
    QString error() const { return m_error; }
    bool busy() const { return m_state == QLatin1String("issuing") || m_state == QLatin1String("printing"); }
    bool hasPending() const { return m_pending.isValid(); }
    int pendingSaleId() const { return m_pending.saleId; }
    QString documentNumber() const { return m_lastDocument; }

    QString taxLetter() const;
    void setTaxLetter(const QString &letter);
    QString department() const;
    void setDepartment(const QString &name);
    int nextDocNumber() const;
    double trackedSince() const;
    void setNextDocNumber(int value);

    // Bonul vânzării abia comise. sale = răspunsul serverului la „vanzare”
    // {id, suma, primit, rest, bilete: [{cod, loc, suma}]}; destName apare pe rândurile bonului.
    // Pe un aparat fără bon obligatoriu se termină imediat, cu succes.
    Q_INVOKABLE void issue(const QVariantMap &sale, const QString &destName, const QString &employeeName);

    // Casierul cere din nou bonul rămas neterminat (după o eroare).
    Q_INVOKABLE void retry();

    // Întreabă din nou de serviciul fiscal (8080); la răspuns reia singur un bon neterminat.
    Q_INVOKABLE void probe();

signals:
    void availabilityChanged();
    void stateChanged();
    void settingsChanged();
    // Doar pentru bonul cerut de pagină (issue/retry), nu pentru recuperarea tăcută.
    void finished(int saleId, bool ok, const QString &message);
    // Orice bon care s-a terminat, cerut sau reluat singur la pornire: tipărit sau rămas
    // neterminat. Pentru jurnalul de pe aparat (istoricul).
    void settled(int saleId, const QString &document, bool printed, const QString &message);

private:
    enum Service { Unknown, Available, Unavailable };

    void setState(const QString &state, const QString &error = QString());
    void begin();
    void recoverIfPending();
    void advanceDocNumber(int used);
    void settle(bool printed, const QString &message);
    void fail(const QString &reason);

    void onDocumentCommitted(const QString &documentNumber);
    void onDocumentUnknown();
    void onPrintSuccessful();
    void onPrintFailed(const QString &reason);
    void onSaleNotSent(const QString &reason);
    void onSaleRejected(const QString &reason);
    void onServiceProbed(bool available);

    SmartOneFiscal *m_client = nullptr;
    SmartOnePrinter *m_printer = nullptr;
    Service m_service = Unknown;
    PendingFiscal m_pending;
    QString m_state = QStringLiteral("idle");
    QString m_error;
    QString m_lastDocument;
    // Bonul a fost cerut de pagină: rezultatul i se anunță prin finished().
    bool m_reportResult = false;
};

#endif // FISCALCONTROLLER_H
