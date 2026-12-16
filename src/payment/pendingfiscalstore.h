#ifndef PENDINGFISCALSTORE_H
#define PENDINGFISCALSTORE_H

#include <QString>
#include <QVariantList>

// Salvată pe disc înainte de a atinge terminalul: Android poate omorî aplicația cât e deschis
// app-ul băncii. Cu documentNumber completat, la recuperare se retipărește, nu se re-emite.
struct PendingFiscal
{
    int nrComand = -1;
    int payId = -1;
    QString payType;         // "C" = numerar, "V" = card
    double total = 0.0;
    double paid = 0.0;
    double change = 0.0;
    QString documentNumber;
    // "card" = așteptăm confirmarea POS, "fiscal" = emiterea/tipărirea bonului
    QString phase;
    QString timestamp;
    QVariantList lines;
    QString oficiant;
    QString employeeName;
    // Singura urmă a unei plăți „RRN Manual”: niciun terminal n-o ține minte.
    QString rrn;
    // Ca o recuperare să nu reapeleze pay_order.
    bool oraclePaid = false;

    bool isValid() const { return nrComand > 0 && !lines.isEmpty(); }
    bool isCommitted() const { return !documentNumber.trimmed().isEmpty(); }
    bool isCardPhase() const { return phase == QLatin1String("card"); }
};

class PendingFiscalStore
{
public:
    static QString filePath();
    static bool save(const PendingFiscal &data);
    static bool load(PendingFiscal &out);
    static bool exists();
    static void remove();
};

#endif // PENDINGFISCALSTORE_H
