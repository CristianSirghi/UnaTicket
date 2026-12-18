#ifndef FISCALSETTINGS_H
#define FISCALSETTINGS_H

#include <QString>

// Setările bonului fiscal ale aparatului (Setări → Terminal fiscal), în QSettings.
// Funcțiile set* întorc true doar când valoarea s-a schimbat.
namespace FiscalSettings {

// Litera TVA SmartOne a biletelor (A, B, C, D); goală până o alege cineva.
QString taxLetter();
bool setTaxLetter(const QString &letter);

QString department();
bool setDepartment(const QString &name);

// docNumber-ul următorului bon: contorul nostru, în seria aparatului.
int nextDocNumber();
bool setNextDocNumber(int value);

} // namespace FiscalSettings

#endif // FISCALSETTINGS_H
