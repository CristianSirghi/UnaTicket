#ifndef PENDINGFISCALSTORE_H
#define PENDINGFISCALSTORE_H

#include <QString>
#include <QVariantList>

// Bonul fiscal al unei vânzări deja comise în baza Gara, încă neconfirmat ca tipărit.
// Salvat pe disc înainte de a atinge serviciul fiscal: Android poate omorî aplicația oricând,
// iar vânzarea există deja, deci bonul trebuie dus la capăt și după repornire.
// Cu documentNumber completat bonul e emis: la reluare se retipărește, nu se re-emite.
struct PendingFiscal
{
    int saleId = -1;          // T1CASALENTA.ID: vânzarea din bază căreia îi aparține bonul
    int docNumber = -1;       // contorul nostru, trimis ca docNumber la 8080/sale (idempotență)
    // docNumber-ul deja trimis pentru această vânzare (-1 = niciunul). La reluare un 409 pe el
    // înseamnă „bonul nostru există”; pe un număr netrimis, că numărul e al altui bon.
    int sentNumber = -1;
    // Aparatul a refuzat numărul trimis: bonul nu există, la reluare se ia numărul din Setări.
    bool rejected = false;
    QString payType;          // "C" = numerar, "V" = card
    double total = 0.0;
    double received = 0.0;
    double change = 0.0;
    QString documentNumber;   // numărul din memoria fiscală, din răspunsul la /sale
    QString employeeName;
    QString department;
    QString timestamp;
    QVariantList lines;       // [{name, amount, tax}] - un rând pe bilet

    bool isValid() const { return saleId > 0 && docNumber > 0 && !lines.isEmpty(); }
    bool isCommitted() const { return !documentNumber.trimmed().isEmpty(); }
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
