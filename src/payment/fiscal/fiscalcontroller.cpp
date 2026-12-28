#include "fiscalcontroller.h"

#include <QGuiApplication>
#include <QTimer>

#include "fiscalreceipt.h"
#include "fiscalsettings.h"
#include "smartonefiscal.h"
#include "smartoneprinter.h"

namespace {

const char *kFooter = "Drum bun!";

} // namespace

FiscalController::FiscalController(SmartOneFiscal *client, SmartOnePrinter *printer, QObject *parent)
    : QObject(parent)
    , m_client(client)
    , m_printer(printer)
{
    connect(m_client, &SmartOneFiscal::fiscalDocumentCommitted, this, &FiscalController::onDocumentCommitted);
    connect(m_client, &SmartOneFiscal::fiscalDocumentUnknown, this, &FiscalController::onDocumentUnknown);
    connect(m_client, &SmartOneFiscal::fiscalPrintSuccessful, this, &FiscalController::onPrintSuccessful);
    connect(m_client, &SmartOneFiscal::fiscalPrintFailed, this, &FiscalController::onPrintFailed);
    connect(m_client, &SmartOneFiscal::fiscalSaleNotSent, this, &FiscalController::onSaleNotSent);
    connect(m_client, &SmartOneFiscal::fiscalSaleRejected, this, &FiscalController::onSaleRejected);
    connect(m_client, &SmartOneFiscal::fiscalServiceProbed, this, &FiscalController::onServiceProbed);
    connect(m_printer, &SmartOnePrinter::availableChanged, this, &FiscalController::availabilityChanged);

    // Din prima pornire a acestei versiuni istoricul știe sigur ce vânzare n-are bon.
    FiscalSettings::trackedSince();

    // Un bon rămas de la o pornire anterioară: vânzarea lui există deja în bază.
    PendingFiscal saved;
    if (PendingFiscalStore::exists() && PendingFiscalStore::load(saved)) {
        m_pending = saved;
        qWarning("[Fiscal] bon neterminat la pornire: vanzarea %d, docNumber %d, document '%s'",
                 saved.saleId, saved.docNumber, qPrintable(saved.documentNumber));
    }

    // La revenirea în prim-plan serviciul fiscal poate fi pornit între timp.
    connect(qGuiApp, &QGuiApplication::applicationStateChanged, this, [this](Qt::ApplicationState s) {
        if (s == Qt::ApplicationActive)
            probe();
    });
    QTimer::singleShot(0, this, &FiscalController::probe);
}

bool FiscalController::required() const
{
    return m_printer && m_printer->terminal();
}

QString FiscalController::blockReason() const
{
    if (!required())
        return QString();
    if (m_pending.isValid())
        return tr("The fiscal receipt of the previous sale was not issued. Issue it before selling again.");
    if (taxLetter().isEmpty())
        return tr("Choose the VAT rate in Settings > Fiscal terminal before selling.");
    if (m_service == Unavailable)
        return tr("The fiscal service does not respond on this terminal. Without it no receipt can be issued.");
    return QString();
}

QString FiscalController::taxLetter() const
{
    return FiscalSettings::taxLetter();
}

void FiscalController::setTaxLetter(const QString &letter)
{
    if (!FiscalSettings::setTaxLetter(letter))
        return;
    emit settingsChanged();
    emit availabilityChanged();
}

QString FiscalController::department() const
{
    return FiscalSettings::department();
}

void FiscalController::setDepartment(const QString &name)
{
    if (FiscalSettings::setDepartment(name))
        emit settingsChanged();
}

int FiscalController::nextDocNumber() const
{
    return FiscalSettings::nextDocNumber();
}

double FiscalController::trackedSince() const
{
    return double(FiscalSettings::trackedSince());
}

void FiscalController::setNextDocNumber(int value)
{
    if (FiscalSettings::setNextDocNumber(value))
        emit settingsChanged();
}

void FiscalController::issue(const QVariantMap &sale, const QString &destName, const QString &employeeName)
{
    const int saleId = sale.value(QStringLiteral("id")).toInt();

    if (!required()) {
        // Fără terminal fiscal (PC, telefon): biletul iese ca până acum, fără bon.
        QTimer::singleShot(0, this, [this, saleId]() { emit finished(saleId, true, QString()); });
        return;
    }

    if (m_pending.isValid()) {
        if (m_pending.saleId == saleId) {
            retry();
            return;
        }
        // Nu trebuia să se ajungă aici: vânzarea e oprită cât există un bon neterminat.
        // Bonul vechi nu se pierde; vânzarea nouă rămâne fără bon și se vede în jurnal.
        qWarning("[Fiscal] vanzarea %d fara bon: bonul vanzarii %d e inca neterminat",
                 saleId, m_pending.saleId);
        QTimer::singleShot(0, this, [this, saleId]() {
            emit finished(saleId, false, tr("The receipt of an earlier sale is still pending. "
                                            "Issue it, then call the administrator about this sale."));
        });
        return;
    }

    PendingFiscal p;
    p.saleId = saleId;
    p.docNumber = nextDocNumber();
    // pay_type din răspunsul serverului: 2 = card (bonul spune „Card”, fără rest)
    p.payType = sale.value(QStringLiteral("pay_type")).toInt() == 2 ? QStringLiteral("V") : QStringLiteral("C");
    p.total = sale.value(QStringLiteral("suma")).toDouble();
    p.received = sale.value(QStringLiteral("primit")).toDouble();
    p.change = qMax(0.0, sale.value(QStringLiteral("rest")).toDouble());
    p.employeeName = employeeName;
    p.department = department();
    p.lines = FiscalPayload::ticketLines(sale, destName, taxLetter());

    if (!p.isValid()) {
        QTimer::singleShot(0, this, [this, saleId]() {
            emit finished(saleId, false, tr("The sale has no tickets to put on the receipt."));
        });
        return;
    }

    m_pending = p;
    m_lastDocument.clear();
    m_reportResult = true;
    begin();
}

void FiscalController::retry()
{
    if (!m_pending.isValid())
        return;
    // Bonul e deja în lucru (reluat singur la pornire): pagina îi așteaptă doar rezultatul.
    m_reportResult = true;
    if (!busy())
        begin();
}

void FiscalController::probe()
{
    if (required())
        m_client->probeFiscalService();
}

void FiscalController::begin()
{
    // Bonul salvat fără cotă (setarea lipsea): o completăm din setarea de acum.
    QVariantList lines;
    for (const QVariant &v : m_pending.lines) {
        QVariantMap line = v.toMap();
        if (line.value(QStringLiteral("tax")).toString().isEmpty())
            line[QStringLiteral("tax")] = taxLetter();
        if (line.value(QStringLiteral("tax")).toString().isEmpty()) {
            PendingFiscalStore::save(m_pending);
            fail(tr("No VAT rate is set. Choose it in Settings > Fiscal terminal, then issue the receipt."));
            return;
        }
        lines.append(line);
    }
    m_pending.lines = lines;

    // Numărul se poate schimba (Setări) doar cât sigur nu există un bon cu cel vechi.
    if (!m_pending.isCommitted() && (m_pending.sentNumber < 0 || m_pending.rejected))
        m_pending.docNumber = nextDocNumber();

    // Punctul de recuperare: scris înainte ca serviciul fiscal să afle de bon.
    PendingFiscalStore::save(m_pending);
    emit availabilityChanged();

    if (m_pending.isCommitted()) {
        // Bonul e emis, doar tipărirea n-a fost confirmată: se retipărește, nu se re-emite.
        m_lastDocument = m_pending.documentNumber;
        setState(QStringLiteral("printing"));
        m_client->reprintDocument(m_pending.documentNumber);
        return;
    }

    setState(QStringLiteral("issuing"));

    FiscalReceipt r;
    r.docNumber = m_pending.docNumber;
    r.lines = m_pending.lines;
    r.total = m_pending.total;
    r.payType = m_pending.payType;
    r.change = m_pending.change;
    r.employeeName = m_pending.employeeName;
    r.department = m_pending.department;
    r.footer = QString::fromUtf8(kFooter);

    m_client->ensureShiftOpen(r.employeeName, [this, r]() {
        const bool resend = m_pending.sentNumber == r.docNumber;
        m_pending.sentNumber = r.docNumber;
        m_pending.rejected = false;
        PendingFiscalStore::save(m_pending);
        m_client->fiscalSaleAndPrint(r, resend);
    });
}

void FiscalController::recoverIfPending()
{
    // Doar la pornire (idle): după o eroare casierul reia singur, ca să nu iasă hârtii în buclă.
    if (!m_pending.isValid() || m_state != QLatin1String("idle") || m_service != Available)
        return;
    qWarning("[Fiscal] reluam bonul vanzarii %d", m_pending.saleId);
    m_reportResult = false;
    begin();
}

void FiscalController::advanceDocNumber(int used)
{
    setNextDocNumber(qMax(nextDocNumber(), used + 1));
}

// Singurul loc unde un bon emis e considerat încheiat (contractul SmartOne, invarianta 1).
void FiscalController::settle(bool printed, const QString &message)
{
    const int saleId = m_pending.saleId;
    emit settled(saleId, m_lastDocument, printed, message);
    PendingFiscalStore::remove();
    m_pending = PendingFiscal();
    emit availabilityChanged();
    setState(QStringLiteral("done"));
    if (m_reportResult) {
        m_reportResult = false;
        emit finished(saleId, printed, message);
    }
}

void FiscalController::setState(const QString &state, const QString &error)
{
    if (m_state == state && m_error == error)
        return;
    m_state = state;
    m_error = error;
    emit stateChanged();
}

void FiscalController::fail(const QString &reason)
{
    // Bonul rămâne pe disc: vânzarea există, deci bonul se va emite la reluare.
    const int saleId = m_pending.saleId;
    emit settled(saleId, m_pending.documentNumber, false, reason);
    setState(QStringLiteral("failed"), reason);
    emit availabilityChanged();
    if (m_reportResult) {
        m_reportResult = false;
        emit finished(saleId, false, reason);
    }
}

void FiscalController::onDocumentCommitted(const QString &documentNumber)
{
    if (!m_pending.isValid())
        return;
    m_pending.documentNumber = documentNumber;
    m_lastDocument = documentNumber;
    PendingFiscalStore::save(m_pending);
    // Numărul se consumă abia când documentul există, ca seria aparatului să nu aibă găuri.
    advanceDocNumber(m_pending.docNumber);
    setState(QStringLiteral("printing"));
}

// Bonul există, dar nu se poate tipări de aici și nici emite din nou: vânzările merg mai departe,
// iar istoricul arată bonul ca netipărit.
void FiscalController::onDocumentUnknown()
{
    if (!m_pending.isValid())
        return;
    m_lastDocument.clear();
    advanceDocNumber(m_pending.docNumber);
    settle(false, tr("The receipt was issued, but it did not print and the terminal did not give its "
                     "number. Print it from the SmartOne app."));
}

void FiscalController::onPrintSuccessful()
{
    if (m_pending.isValid())
        settle(true, QString());
}

void FiscalController::onPrintFailed(const QString &reason)
{
    if (!m_pending.isValid())
        return;
    fail(reason);
}

void FiscalController::onSaleNotSent(const QString &reason)
{
    if (!m_pending.isValid())
        return;
    fail(reason);
}

void FiscalController::onSaleRejected(const QString &reason)
{
    if (!m_pending.isValid())
        return;
    m_pending.sentNumber = -1;
    m_pending.rejected = true;
    PendingFiscalStore::save(m_pending);
    fail(reason);
}

void FiscalController::onServiceProbed(bool available)
{
    const Service s = available ? Available : Unavailable;
    if (s != m_service) {
        m_service = s;
        emit availabilityChanged();
    }
    if (available)
        recoverIfPending();
}
