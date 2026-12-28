#include "cardpayment.h"

#include <QGuiApplication>

#include "smartonepos.h"
#include "smartoneprinter.h"

namespace {

const int kPollMs = 1500;

const char *kCharging = "charging";
const char *kApproved = "approved";
const char *kCancelling = "cancelling";
const char *kCancelFailed = "cancelFailed";

} // namespace

CardPayment::CardPayment(SmartOnePos *pos, SmartOnePrinter *printer, QObject *parent)
    : QObject(parent)
    , m_pos(pos)
    , m_printer(printer)
{
    m_pollTimer.setSingleShot(true);
    m_pollTimer.setInterval(kPollMs);
    connect(&m_pollTimer, &QTimer::timeout, this, &CardPayment::poll);

    connect(m_pos, &SmartOnePos::dispatched, this, &CardPayment::onDispatched);
    connect(m_pos, &SmartOnePos::checkApproved, this, &CardPayment::onApproved);
    connect(m_pos, &SmartOnePos::checkFailed, this, &CardPayment::onFailed);
    connect(m_pos, &SmartOnePos::checkNotFound, this, &CardPayment::onNotFound);
    connect(m_pos, &SmartOnePos::checkPending, this, &CardPayment::onPending);
    connect(m_printer, &SmartOnePrinter::availableChanged, this, &CardPayment::availableChanged);

    // O plată rămasă de la o pornire anterioară: se reia de unde a rămas.
    PendingCard saved;
    if (PendingCardStore::load(saved)) {
        m_pending = saved;
        m_state = saved.phase;
        m_message = saved.reason;
        qWarning("[Card] plata %s ramasa la pornire: %s, %.2f MDL",
                 qPrintable(saved.payId), qPrintable(saved.phase), saved.amount);
        // cererea de atunci s-a încheiat odată cu procesul: „negăsit” înseamnă „n-a ajuns”
        m_dispatched = true;
        if (m_state == QLatin1String(kCharging) || m_state == QLatin1String(kCancelling))
            schedulePoll();
    }

    // Payment Core ne readuce în față la sfârșitul plății: rezultatul se cere pe loc.
    connect(qGuiApp, &QGuiApplication::applicationStateChanged, this, [this](Qt::ApplicationState s) {
        if (s == Qt::ApplicationActive)
            poll();
    });
}

bool CardPayment::available() const
{
    return m_printer && m_printer->terminal();
}

QString CardPayment::currentOperation() const
{
    if (m_state == QLatin1String(kCancelling))
        return m_pending.payId + QStringLiteral("-A") + QString::number(m_pending.cancelAttempt);
    return m_pending.payId;
}

bool CardPayment::start(const QString &payId, double amount, const QString &label,
                        const QVariantMap &sale)
{
    if (m_pending.isValid() || payId.isEmpty() || amount <= 0.0)
        return false;

    PendingCard p;
    p.payId = payId;
    p.amount = amount;
    p.phase = QString::fromLatin1(kCharging);
    p.label = label;
    p.sale = sale;
    // Fără fișierul salvat nu se ia niciun ban: după o repornire plata s-ar pierde.
    if (!PendingCardStore::save(p)) {
        note(payId, QStringLiteral("refuzat"), QString());
        setState(QStringLiteral("failed"), tr("The card payment could not be saved on the terminal. Try again."));
        return false;
    }
    m_pending = p;
    m_dispatched = false;
    m_dispatchMessage.clear();
    qInfo("[Card] plata %s: %.2f MDL", qPrintable(payId), amount);
    setState(QString::fromLatin1(kCharging));
    m_pos->startSale(payId, amount);
    return true;
}

void CardPayment::abort()
{
    if (m_state != QLatin1String(kCharging))
        return;
    m_pos->abort(m_pending.payId);
    poll();
}

void CardPayment::cancel(const QString &reason)
{
    if (m_state != QLatin1String(kApproved) && m_state != QLatin1String(kCancelFailed))
        return;
    // la o nouă încercare (după cancelFailed) motivul rămâne cel dintâi
    if (!reason.isEmpty())
        m_pending.reason = reason;
    m_pending.cancelAttempt += 1;
    savePhase(QString::fromLatin1(kCancelling));
    m_dispatched = false;
    m_dispatchMessage.clear();
    qWarning("[Card] anulez plata %s (RRN %s): %s", qPrintable(m_pending.payId),
             qPrintable(m_pending.rrn), qPrintable(reason));
    setState(QString::fromLatin1(kCancelling), m_pending.reason);
    m_pos->startCancel(currentOperation(), m_pending.amount, m_pending.rrn);
}

void CardPayment::finish()
{
    if (m_state != QLatin1String(kApproved))
        return;
    qInfo("[Card] plata %s legata de vanzare", qPrintable(m_pending.payId));
    clearPending();
    setState(QStringLiteral("idle"));
}

void CardPayment::dismiss()
{
    if (m_state == QLatin1String("failed") || m_state == QLatin1String("cancelled"))
        setState(QStringLiteral("idle"));
}

void CardPayment::forget()
{
    if (m_state != QLatin1String(kCancelFailed))
        return;
    qWarning("[Card] plata %s (RRN %s, %.2f MDL) inchisa fara anulare: %s",
             qPrintable(m_pending.payId), qPrintable(m_pending.rrn), m_pending.amount,
             qPrintable(m_message));
    clearPending();
    setState(QStringLiteral("idle"));
}

void CardPayment::setState(const QString &state, const QString &message)
{
    m_state = state;
    m_message = message;
    emit stateChanged();
}

void CardPayment::savePhase(const QString &phase)
{
    m_pending.phase = phase;
    if (!PendingCardStore::save(m_pending))
        qWarning("[Card] plata %s: faza %s nu s-a salvat", qPrintable(m_pending.payId), qPrintable(phase));
}

void CardPayment::note(const QString &payId, const QString &card, const QString &message)
{
    QVariantMap fields { { QStringLiteral("card"), card }, { QStringLiteral("mesaj"), message } };
    if (card == QLatin1String("refuzat"))
        fields.insert(QStringLiteral("stare"), QStringLiteral("esuat"));
    if (card == QLatin1String("aprobat"))
        fields.insert(QStringLiteral("rrn"), m_pending.rrn);
    emit noted(payId, fields);
}

void CardPayment::clearPending()
{
    m_pollTimer.stop();
    m_pending = PendingCard();
    PendingCardStore::remove();
}

void CardPayment::schedulePoll()
{
    if (m_state == QLatin1String(kCharging) || m_state == QLatin1String(kCancelling))
        m_pollTimer.start();
}

void CardPayment::poll()
{
    if (m_checking)
        return;
    if (m_state != QLatin1String(kCharging) && m_state != QLatin1String(kCancelling))
        return;
    m_pollTimer.stop();
    m_checking = true;
    m_pos->check(currentOperation());
}

void CardPayment::onDispatched(const QString &id, bool reached, const QString &message)
{
    if (id != currentOperation())
        return;
    if (!reached) {
        // Payment Core n-a primit cererea: nu s-a luat (sau anulat) nimic.
        if (m_state == QLatin1String(kCharging)) {
            note(m_pending.payId, QStringLiteral("refuzat"), message);
            clearPending();
            setState(QStringLiteral("failed"), message);
        } else if (m_state == QLatin1String(kCancelling)) {
            note(m_pending.payId, QStringLiteral("neanulat"), message);
            savePhase(QString::fromLatin1(kCancelFailed));
            setState(QString::fromLatin1(kCancelFailed), message);
        }
        return;
    }
    m_dispatched = true;
    m_dispatchMessage = message;
    poll();
}

void CardPayment::onApproved(const QString &id, const QJsonObject &data)
{
    m_checking = false;
    if (id != currentOperation())
        return;
    if (m_state == QLatin1String(kCharging)) {
        m_pending.rrn = data.value(QStringLiteral("rrn")).toString();
        m_pending.authCode = data.value(QStringLiteral("auth")).toString();
        m_pending.cardNumber = data.value(QStringLiteral("card_num")).toString();
        savePhase(QString::fromLatin1(kApproved));
        note(m_pending.payId, QStringLiteral("aprobat"), QString());
        qInfo("[Card] plata %s aprobata, RRN %s", qPrintable(id), qPrintable(m_pending.rrn));
        setState(QString::fromLatin1(kApproved));
    } else if (m_state == QLatin1String(kCancelling)) {
        qInfo("[Card] plata %s anulata", qPrintable(m_pending.payId));
        const QString reason = m_pending.reason;
        note(m_pending.payId, QStringLiteral("anulat"), reason);
        clearPending();
        setState(QStringLiteral("cancelled"), reason);
    }
}

void CardPayment::onFailed(const QString &id, const QString &message)
{
    m_checking = false;
    if (id != currentOperation())
        return;
    qWarning("[Card] %s esuata: %s", qPrintable(id), qPrintable(message));
    if (m_state == QLatin1String(kCharging)) {
        note(m_pending.payId, QStringLiteral("refuzat"), message);
        clearPending();
        setState(QStringLiteral("failed"), message);
    } else if (m_state == QLatin1String(kCancelling)) {
        note(m_pending.payId, QStringLiteral("neanulat"), message);
        savePhase(QString::fromLatin1(kCancelFailed));
        setState(QString::fromLatin1(kCancelFailed), message);
    }
}

void CardPayment::onNotFound(const QString &id)
{
    m_checking = false;
    if (id != currentOperation())
        return;
    if (!m_dispatched) {
        // Payment Core încă n-a răspuns la /sale: poate nici n-a înregistrat-o
        schedulePoll();
        return;
    }
    QString message = m_dispatchMessage;
    if (message.isEmpty()) {
        message = m_state == QLatin1String(kCancelling)
            ? tr("The cancellation did not reach the card app.")
            : tr("The payment did not reach the card app. Nothing was charged.");
    }
    onFailed(id, message);
}

void CardPayment::onPending(const QString &id)
{
    m_checking = false;
    if (id == currentOperation())
        schedulePoll();
}
