#ifndef FISCALRECEIPT_H
#define FISCALRECEIPT_H

#include <QJsonObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QtMath>

// Un bon fiscal: rândurile {name, amount (lei), tax (litera SmartOne)}, câte unul pe bilet.
struct FiscalReceipt
{
    int docNumber = 0;        // contorul nostru: aparatul refuză numere din afara secvenței lui
    QVariantList lines;
    double total = 0.0;
    QString payType;          // "C" numerar, "V" card
    double change = 0.0;
    QString employeeName;
    QString department;
    QString footer;
};

namespace FiscalPayload {

// Rândurile bonului pentru o vânzare Gara (răspunsul la „vanzare”, cu bilete: [{cod, loc, suma}]):
// câte unul pe bilet, „Bilet <cod> <destinație>, loc N”, cu litera TVA dată.
QVariantList ticketLines(const QVariantMap &sale, const QString &destName, const QString &taxLetter);

// Corpul cererii 8080/sale. Sumele în bani (×100), cantitățile ×1000. Pur, fără rețea.
QJsonObject sale(const FiscalReceipt &receipt);

inline int toBani(double amount)
{
    return static_cast<int>(qRound(amount * 100.0));
}

} // namespace FiscalPayload

#endif // FISCALRECEIPT_H
