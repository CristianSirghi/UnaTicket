#include "systemtheme.h"

#include <QGuiApplication>

#if defined(Q_OS_ANDROID)
#include <QAndroidJniEnvironment>
#include <QAndroidJniObject>
#include <QtAndroid>
#elif defined(Q_OS_WIN)
#include <QSettings>
#endif

namespace {

// Nicio platformă nu anunță schimbarea temei în Qt 5.15; o citire costă câteva apeluri.
constexpr int kPollMs = 2000;

} // namespace

bool platformSystemDark();

#ifndef Q_OS_IOS
bool platformSystemDark()
{
#if defined(Q_OS_ANDROID)
    const QAndroidJniObject context = QtAndroid::androidContext();
    if (!context.isValid())
        return false;

    const QAndroidJniObject resources =
        context.callObjectMethod("getResources", "()Landroid/content/res/Resources;");
    const QAndroidJniObject config = resources.isValid()
        ? resources.callObjectMethod("getConfiguration", "()Landroid/content/res/Configuration;")
        : QAndroidJniObject();

    QAndroidJniEnvironment env;
    if (env->ExceptionCheck()) {
        env->ExceptionClear();
        return false;
    }
    if (!config.isValid())
        return false;

    // Configuration.UI_MODE_NIGHT_MASK / UI_MODE_NIGHT_YES
    const jint uiMode = config.getField<jint>("uiMode");
    return (uiMode & 0x30) == 0x20;
#elif defined(Q_OS_WIN)
    const QSettings personalize(
        QStringLiteral("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize"),
        QSettings::NativeFormat);
    return personalize.value(QStringLiteral("AppsUseLightTheme"), 1).toInt() == 0;
#else
    return false;
#endif
}
#endif

SystemTheme::SystemTheme(QObject *parent)
    : QObject(parent)
{
    m_poll.setInterval(kPollMs);
    connect(&m_poll, &QTimer::timeout, this, &SystemTheme::refresh);

    connect(qGuiApp, &QGuiApplication::applicationStateChanged, this,
            [this](Qt::ApplicationState state) {
                if (state == Qt::ApplicationActive) {
                    refresh();
                    m_poll.start();
                } else {
                    m_poll.stop();
                }
            });

    refresh();
    m_poll.start();
}

void SystemTheme::refresh()
{
    const bool next = platformSystemDark();
    if (next == m_dark)
        return;
    m_dark = next;
    emit darkChanged();
}
