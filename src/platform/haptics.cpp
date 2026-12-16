#include "haptics.h"

#include <QSettings>

#ifdef Q_OS_ANDROID
#include <QAndroidJniObject>
#endif

namespace {

const char *kSettingsKey = "haptics/enabled";

#ifdef Q_OS_ANDROID
// Numele clasei Java e un șir: o greșeală se vede abia pe telefon.
const char *kHelper = "md/una/unaticket/Haptics";
#endif

} // namespace

Haptics::Haptics(QObject *parent)
    : QObject(parent)
{
    m_enabled = QSettings().value(QString::fromLatin1(kSettingsKey), true).toBool();
}

void Haptics::setEnabled(bool on)
{
    if (m_enabled == on)
        return;
    m_enabled = on;
    QSettings().setValue(QString::fromLatin1(kSettingsKey), on);
    emit enabledChanged();
}

bool Haptics::throttled(QElapsedTimer &last, qint64 ms)
{
    if (last.isValid() && last.elapsed() < ms)
        return true;
    last.restart();
    return false;
}

void Haptics::reject()
{
    if (!m_enabled || throttled(m_lastReject, 300))
        return;
#ifdef Q_OS_ANDROID
    QAndroidJniObject::callStaticMethod<void>(kHelper, "vibrate", "(I)V", jint(180));
#endif
}

void Haptics::error()
{
    if (!m_enabled || throttled(m_lastError, 1500))
        return;
#ifdef Q_OS_ANDROID
    QAndroidJniObject::callStaticMethod<void>(kHelper, "doubleBuzz", "()V");
#endif
}

void Haptics::tick()
{
    if (!m_enabled || throttled(m_lastTick, 300))
        return;
#ifdef Q_OS_ANDROID
    QAndroidJniObject::callStaticMethod<void>(kHelper, "vibrate", "(I)V", jint(70));
#endif
}
