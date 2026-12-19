#include "fiscalsettings.h"

#include <QDateTime>
#include <QSettings>
#include <QStringList>

namespace {

const char *kTaxLetterKey = "fiscal/taxLetter";
const char *kDepartmentKey = "fiscal/department";
const char *kNextDocKey = "fiscal/nextDocNumber";
const char *kTrackedSinceKey = "fiscal/trackedSince";

} // namespace

QString FiscalSettings::taxLetter()
{
    return QSettings().value(QLatin1String(kTaxLetterKey)).toString();
}

bool FiscalSettings::setTaxLetter(const QString &letter)
{
    const QString l = letter.trimmed().toUpper();
    static const QStringList known { QStringLiteral("A"), QStringLiteral("B"),
                                     QStringLiteral("C"), QStringLiteral("D") };
    if ((!l.isEmpty() && !known.contains(l)) || l == taxLetter())
        return false;
    QSettings().setValue(QLatin1String(kTaxLetterKey), l);
    return true;
}

QString FiscalSettings::department()
{
    return QSettings().value(QLatin1String(kDepartmentKey), QStringLiteral("Bilete")).toString();
}

bool FiscalSettings::setDepartment(const QString &name)
{
    const QString n = name.trimmed();
    if (n == department())
        return false;
    QSettings().setValue(QLatin1String(kDepartmentKey), n);
    return true;
}

int FiscalSettings::nextDocNumber()
{
    return qMax(1, QSettings().value(QLatin1String(kNextDocKey), 1).toInt());
}

qint64 FiscalSettings::trackedSince()
{
    QSettings s;
    qint64 since = s.value(QLatin1String(kTrackedSinceKey), 0).toLongLong();
    if (since <= 0) {
        since = QDateTime::currentSecsSinceEpoch();
        s.setValue(QLatin1String(kTrackedSinceKey), since);
    }
    return since;
}

bool FiscalSettings::setNextDocNumber(int value)
{
    const int v = qMax(1, value);
    if (v == nextDocNumber())
        return false;
    QSettings().setValue(QLatin1String(kNextDocKey), v);
    return true;
}
