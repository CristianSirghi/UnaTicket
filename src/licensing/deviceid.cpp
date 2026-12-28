#include "deviceid.h"

#include <QSettings>
#include <QUuid>

#ifdef Q_OS_ANDROID
#include <QAndroidJniEnvironment>
#include <QAndroidJniObject>
#include <QtAndroid>
#endif

namespace {

const char kSettingsKey[] = "device/id";

QString fallbackId()
{
    QSettings s;
    QString id = s.value(kSettingsKey).toString();
    if (id.isEmpty()) {
        id = QUuid::createUuid().toString(QUuid::WithoutBraces);
        s.setValue(kSettingsKey, id);
    }
    return id;
}

#ifdef Q_OS_ANDROID
QString androidId()
{
    const QAndroidJniObject resolver = QtAndroid::androidContext().callObjectMethod(
        "getContentResolver", "()Landroid/content/ContentResolver;");
    const QAndroidJniObject key = QAndroidJniObject::fromString(QStringLiteral("android_id"));
    const QAndroidJniObject id = QAndroidJniObject::callStaticObjectMethod(
        "android/provider/Settings$Secure", "getString",
        "(Landroid/content/ContentResolver;Ljava/lang/String;)Ljava/lang/String;",
        resolver.object(), key.object<jstring>());
    QAndroidJniEnvironment env;
    if (env->ExceptionCheck()) {
        env->ExceptionClear();
        return QString();
    }
    return id.isValid() ? id.toString().trimmed() : QString();
}
#endif

} // namespace

QString deviceIdText()
{
    static QString cached;
    if (!cached.isEmpty())
        return cached;
#ifdef Q_OS_ANDROID
    cached = androidId();
    // Valoarea pe care unele versiuni de Android o întorc la toate aparatele.
    if (cached == QLatin1String("9774d56d682e549c"))
        cached.clear();
#endif
    if (cached.isEmpty())
        cached = fallbackId();
    return cached;
}
