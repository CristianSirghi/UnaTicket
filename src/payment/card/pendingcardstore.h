#ifndef PENDINGCARDSTORE_H
#define PENDINGCARDSTORE_H

#include <QString>
#include <QVariantMap>

// Plata cu cardul începută și încă nelegată de o vânzare din bază. Se scrie pe disc înainte de
// Payment Core (8888/sale): Android poate omorî aplicația cât Payment Core e în față, iar banii
// clientului pot fi deja luați. Se șterge doar când știm sigur ce s-a întâmplat: plata a eșuat
// (nu s-a luat nimic), vânzarea s-a înregistrat, sau plata a fost anulată pe terminal.
struct PendingCard
{
    QString payId;          // pay_id la Payment Core = op_id al vânzării la server
    double amount = 0.0;    // MDL
    // charging (pe terminal), approved (bani luați, vânzarea nu e încă sigur în bază),
    // cancelling (se anulează pe terminal), cancelFailed (anularea n-a reușit)
    QString phase;
    QString rrn;
    QString authCode;
    QString cardNumber;     // mascat, ca de la terminal
    QString label;          // destinația, pentru bonul fiscal dacă vânzarea se găsește după repornire
    // Cererea „vanzare” de trimis după plată (fără rrn/auth): după o repornire vânzarea se
    // termină cu ea, cu același op_id. Goală în fișierele scrise înainte de ea.
    QVariantMap sale;
    QString reason;         // de ce se anulează
    int cancelAttempt = 0;  // fiecare anulare are pay_id-ul ei: <payId>-A<n>
    QString timestamp;

    bool isValid() const { return !payId.isEmpty() && amount > 0.0 && !phase.isEmpty(); }
};

class PendingCardStore
{
public:
    static bool save(const PendingCard &data);
    static bool load(PendingCard &out);
    static void remove();
};

#endif // PENDINGCARDSTORE_H
