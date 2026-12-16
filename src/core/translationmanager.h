#pragma once

#include <QObject>
#include <QTranslator>

class QQmlApplicationEngine;

class TranslationManager : public QObject
{
    Q_OBJECT

public:
    // Motorul se dă prin setEngine: obiectul e declarat înaintea motorului ca să fie distrus după
    // el.
    explicit TranslationManager(QObject *parent = nullptr);

    void setEngine(QQmlApplicationEngine *engine);

    Q_INVOKABLE void setLanguage(const QString &languageCode);

private:
    QQmlApplicationEngine *m_engine = nullptr;
    QTranslator m_translator;
};
