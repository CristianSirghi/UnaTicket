#ifndef CARDPAYMENT_H
#define CARDPAYMENT_H

#include <QJsonObject>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantMap>

#include "pendingcardstore.h"

class SmartOnePos;
class SmartOnePrinter;

// Plata cu cardul a unei vânzări de bilete, expusă în QML ca `card`.
//
// Ordinea e cea din ghidul Gara (6.1): serverul calculează suma, terminalul ia banii, abia
// apoi vânzarea se înregistrează (COMMIT). Pagina de card leagă pașii; aici e doar terminalul:
// plata, rezultatul ei și anularea când baza refuză vânzarea după ce banii au fost luați.
//
// Stări: idle; charging (plata e pe terminal); approved (bani luați, pagina înregistrează
// vânzarea); cancelling (se anulează pe terminal); cancelled (anulată, banii revin pe card);
// cancelFailed (anularea n-a reușit, se poate încerca din nou); failed (nu s-a luat nimic).
// charging, approved, cancelling și cancelFailed sunt salvate pe disc (hasPending): după
// repornire plata se reia de unde a rămas, iar o vânzare nouă cu cardul e oprită până atunci.
class CardPayment : public QObject
{
    Q_OBJECT
    // Plata cu cardul există doar pe terminalul SmartOne.
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    Q_PROPERTY(QString state READ state NOTIFY stateChanged)
    // De ce a eșuat plata, de ce se anulează, sau de ce n-a reușit anularea.
    Q_PROPERTY(QString message READ message NOTIFY stateChanged)
    Q_PROPERTY(bool hasPending READ hasPending NOTIFY stateChanged)
    Q_PROPERTY(QString payId READ payId NOTIFY stateChanged)
    Q_PROPERTY(double amount READ amount NOTIFY stateChanged)
    Q_PROPERTY(QString rrn READ rrn NOTIFY stateChanged)
    Q_PROPERTY(QString authCode READ authCode NOTIFY stateChanged)
    Q_PROPERTY(QString cardNumber READ cardNumber NOTIFY stateChanged)
    Q_PROPERTY(QString label READ label NOTIFY stateChanged)
    // Cererea „vanzare” salvată la start (fără rrn/auth); goală la o plată din versiuni vechi.
    Q_PROPERTY(QVariantMap sale READ sale NOTIFY stateChanged)

public:
    CardPayment(SmartOnePos *pos, SmartOnePrinter *printer, QObject *parent = nullptr);

    bool available() const;
    QString state() const { return m_state; }
    QString message() const { return m_message; }
    bool hasPending() const { return m_pending.isValid(); }
    QString payId() const { return m_pending.payId; }
    double amount() const { return m_pending.amount; }
    QString rrn() const { return m_pending.rrn; }
    QString authCode() const { return m_pending.authCode; }
    QString cardNumber() const { return m_pending.cardNumber; }
    QString label() const { return m_pending.label; }
    QVariantMap sale() const { return m_pending.sale; }

    // Pornește plata pe terminal. payId = op_id-ul vânzării (unul nou pentru fiecare încercare),
    // sale = cererea „vanzare” cu acest op_id, salvată ca vânzarea să se poată termina și după
    // o repornire. false dacă o plată anterioară nu s-a lămurit încă sau nu s-a putut salva.
    Q_INVOKABLE bool start(const QString &payId, double amount, const QString &label,
                           const QVariantMap &sale);
    // Oprește plata cât clientul n-a plătit încă; rezultatul vine tot de la terminal.
    Q_INVOKABLE void abort();
    // Baza a refuzat vânzarea după ce banii au fost luați: plata se anulează pe terminal.
    // reason gol = motivul de data trecută (o nouă încercare după cancelFailed).
    Q_INVOKABLE void cancel(const QString &reason);
    // Vânzarea s-a înregistrat: plata e legată de ea, nu mai e nimic de urmărit.
    Q_INVOKABLE void finish();
    // Casierul a văzut rezultatul (eșuat, anulat): înapoi la idle.
    Q_INVOKABLE void dismiss();
    // Anularea nu reușește deloc: casierul rezolvă altfel (administratorul, banca).
    Q_INVOKABLE void forget();

signals:
    void availableChanged();
    void stateChanged();
    // Pentru jurnalul local (istoricul): plata cu cardul nu ajunge la server dacă nu trece. Se
    // anunță de aici, nu din pagină: după o repornire plata se poate încheia fără nicio pagină.
    void noted(const QString &payId, const QVariantMap &fields);

private:
    QString currentOperation() const;
    void setState(const QString &state, const QString &message = QString());
    void savePhase(const QString &phase);
    void note(const QString &payId, const QString &card, const QString &message);
    void clearPending();
    void schedulePoll();
    void poll();

    void onDispatched(const QString &id, bool reached, const QString &message);
    void onApproved(const QString &id, const QJsonObject &data);
    void onFailed(const QString &id, const QString &message);
    void onNotFound(const QString &id);
    void onPending(const QString &id);

    SmartOnePos *m_pos = nullptr;
    SmartOnePrinter *m_printer = nullptr;
    PendingCard m_pending;
    QString m_state = QStringLiteral("idle");
    QString m_message;
    // Payment Core a răspuns la /sale sau /cancel: abia de acum „negăsit” înseamnă „n-a ajuns”.
    bool m_dispatched = false;
    QString m_dispatchMessage;
    bool m_checking = false;
    QTimer m_pollTimer;
};

#endif // CARDPAYMENT_H
