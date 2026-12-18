#ifndef FISCALTEXT_H
#define FISCALTEXT_H

#include <QString>

// Aparatul fiscal tipărește doar ASCII: chirilicele se transcriu, diacriticele și ghilimelele
// tipografice se înlocuiesc cu echivalentul lor simplu.
namespace FiscalText {

QString toAscii(const QString &text);

} // namespace FiscalText

#endif // FISCALTEXT_H
