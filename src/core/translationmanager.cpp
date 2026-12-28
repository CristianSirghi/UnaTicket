#include "translationmanager.h"

#include <QCoreApplication>
#include <QQmlApplicationEngine>

TranslationManager::TranslationManager(QObject *parent)
    : QObject(parent)
{
}

void TranslationManager::setEngine(QQmlApplicationEngine *engine)
{
    m_engine = engine;
}

void TranslationManager::setLanguage(const QString &languageCode)
{
    qApp->removeTranslator(&m_translator);

    // Sursa qsTr() e în engleză, deci "en" nu cere .qm.
    if (languageCode != QLatin1String("en")) {
        const QString qmFile = QStringLiteral("ticket_%1").arg(languageCode);
        if (m_translator.load(qmFile, QStringLiteral(":/i18n")))
            qApp->installTranslator(&m_translator);
    }

    if (m_engine) {
        // de aici își ia Gara.js limba pentru numele zilelor și lunilor (Qt.uiLanguage)
        m_engine->setUiLanguage(languageCode);
        m_engine->retranslate();
    }
}
