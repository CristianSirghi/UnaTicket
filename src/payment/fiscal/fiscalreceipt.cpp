#include "fiscalreceipt.h"

#include <QDateTime>
#include <QJsonArray>
#include <QMap>

#include "fiscaltext.h"

using FiscalPayload::toBani;

namespace {

// Literele SmartOne și cotele lor: A=20, B=8, C=6, D=0. Aparatul tipărește cota din tabelul
// lui propriu, după literă (dovedit în UnaWaiter); ce trimitem aici e doar ce declarăm.
bool taxForLetter(const QString &code, int *prcX100, double *rate)
{
    const QString c = code.trimmed().toUpper();
    if (c == QLatin1String("A")) {
        *prcX100 = 2000; *rate = 0.20;
    } else if (c == QLatin1String("B")) {
        *prcX100 = 800;  *rate = 0.08;
    } else if (c == QLatin1String("C")) {
        *prcX100 = 600;  *rate = 0.06;
    } else if (c == QLatin1String("D")) {
        *prcX100 = 0;    *rate = 0.00;
    } else {
        return false;
    }
    return true;
}

// sumă × r/(1+r): prețul biletului include TVA.
int taxFromInclusive(int amountBani, double rate)
{
    return static_cast<int>(qRound(amountBani * rate / (1.0 + rate)));
}

QString paymentName(const QString &payType)
{
    if (payType == QLatin1String("C"))
        return QStringLiteral("Numerar");
    if (payType == QLatin1String("V"))
        return QStringLiteral("Card");
    return QStringLiteral("Necunoscut");
}

} // namespace

QVariantList FiscalPayload::ticketLines(const QVariantMap &sale, const QString &destName,
                                        const QString &taxLetter)
{
    const QString dest = destName.trimmed();
    QVariantList lines;
    for (const QVariant &v : sale.value(QStringLiteral("bilete")).toList()) {
        const QVariantMap b = v.toMap();
        QString name = QStringLiteral("Bilet ") + b.value(QStringLiteral("cod")).toString();
        if (!dest.isEmpty())
            name += QLatin1Char(' ') + dest;
        const int loc = b.value(QStringLiteral("loc")).toInt();
        if (loc > 0)
            name += QStringLiteral(", loc ") + QString::number(loc);

        QVariantMap line;
        line[QStringLiteral("name")] = name;
        line[QStringLiteral("amount")] = b.value(QStringLiteral("suma")).toDouble();
        line[QStringLiteral("tax")] = taxLetter;
        lines.append(line);
    }
    return lines;
}

QJsonObject FiscalPayload::sale(const FiscalReceipt &receipt)
{
    QJsonObject root;
    root[QStringLiteral("date")] = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"));
    // Contorul nostru, nu id-ul vânzării: aparatul validează numărul față de secvența lui
    // („Invalid docNumber '382766'” în UnaWaiter). Idempotența vine din pending_fiscal.json.
    root[QStringLiteral("docNumber")] = QString::number(receipt.docNumber);
    const QString employee = FiscalText::toAscii(receipt.employeeName).trimmed();
    root[QStringLiteral("employeeName")] = employee.isEmpty() ? QStringLiteral("Casier") : employee;
    const QString department = FiscalText::toAscii(receipt.department).trimmed();
    root[QStringLiteral("departmentName")] = department.isEmpty() ? QStringLiteral("Bilete") : department;
    root[QStringLiteral("currency")] = QStringLiteral("MDL");
    root[QStringLiteral("printFooter")] = FiscalText::toAscii(receipt.footer);
    root[QStringLiteral("genPreview")] = false;

    QJsonArray items;
    QMap<QString, QJsonObject> taxSummary;
    int totalBani = 0;

    for (const QVariant &lineVar : receipt.lines) {
        const QVariantMap line = lineVar.toMap();
        const int amountBani = toBani(line.value(QStringLiteral("amount")).toDouble());
        const QString letter = line.value(QStringLiteral("tax")).toString().trimmed().toUpper();

        int prcX100 = 0;
        double rate = 0.0;
        // Litera e verificată înainte de vânzare (FiscalController); aici doar nu inventăm una.
        taxForLetter(letter, &prcX100, &rate);
        const int taxBani = taxFromInclusive(amountBani, rate);
        totalBani += amountBani;

        qInfo("[SmartOne][TVA] litera=%s cota=%d.%02d%% suma=%d bani tva=%d bani",
              qPrintable(letter), prcX100 / 100, prcX100 % 100, amountBani, taxBani);

        QJsonObject tax;
        tax[QStringLiteral("taxName")] = QStringLiteral("TVA ") + letter;
        tax[QStringLiteral("taxCode")] = letter;
        tax[QStringLiteral("taxPrc")] = prcX100;
        tax[QStringLiteral("amount")] = amountBani;
        tax[QStringLiteral("taxAmount")] = taxBani;
        tax[QStringLiteral("calcType")] = 1;

        QJsonArray taxes;
        taxes.append(tax);

        QJsonObject item;
        // Același id ca în UnaWaiter, unde e verificat pe terminal; aparatul nu are nomenclator.
        item[QStringLiteral("itemId")] = QStringLiteral("7");
        item[QStringLiteral("itemName")] = FiscalText::toAscii(line.value(QStringLiteral("name")).toString()).trimmed();
        item[QStringLiteral("itemQty")] = 1000;              // un bilet; cantitatea e ×1000
        item[QStringLiteral("itemPrice")] = amountBani;
        item[QStringLiteral("itemAmount")] = amountBani;
        item[QStringLiteral("discount")] = 0;
        item[QStringLiteral("taxes")] = taxes;
        items.append(item);

        if (!taxSummary.contains(letter)) {
            taxSummary.insert(letter, tax);
        } else {
            QJsonObject &acc = taxSummary[letter];
            acc[QStringLiteral("amount")] = acc.value(QStringLiteral("amount")).toInt() + amountBani;
            acc[QStringLiteral("taxAmount")] = acc.value(QStringLiteral("taxAmount")).toInt() + taxBani;
        }
    }

    // Totalul bonului e suma rândurilor, ca aparatul să nu găsească o diferență de un ban.
    if (totalBani != toBani(receipt.total))
        qWarning("[SmartOne] suma biletelor %d bani difera de totalul vanzarii %d bani",
                 totalBani, toBani(receipt.total));
    root[QStringLiteral("amount")] = totalBani;
    root[QStringLiteral("items")] = items;

    QJsonArray globalTaxes;
    for (const QJsonObject &t : taxSummary.values())
        globalTaxes.append(t);
    root[QStringLiteral("taxes")] = globalTaxes;

    QJsonObject payment;
    payment[QStringLiteral("type")] = receipt.payType;
    payment[QStringLiteral("name")] = paymentName(receipt.payType);
    payment[QStringLiteral("amount")] = totalBani;
    payment[QStringLiteral("change")] = toBani(receipt.change);

    QJsonArray payments;
    payments.append(payment);
    root[QStringLiteral("payments")] = payments;

    return root;
}
