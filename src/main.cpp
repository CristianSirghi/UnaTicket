#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include <QWindow>

#include "applog.h"
#include "appversion.h"
#include "cardpayment.h"
#include "fiscalcontroller.h"
#include "fiscalreprint.h"
#include "garaclient.h"
#include "haptics.h"
#include "keyboarddismiss.h"
#include "networkwatch.h"
#include "salehistory.h"
#include "safearea.h"
#include "smartonefiscal.h"
#include "smartonepos.h"
#include "smartoneprinter.h"
#include "systemtheme.h"
#include "translationmanager.h"

#ifdef Q_OS_ANDROID
#include <QtAndroid>
#endif

int main(int argc, char *argv[])
{
    QCoreApplication::setAttribute(Qt::AA_EnableHighDpiScaling);
#ifdef Q_OS_ANDROID
    // Trebuie setat înainte de QGuiApplication.
    qputenv("QT_QPA_NO_TEXT_HANDLES", "1");
#endif
    QGuiApplication app(argc, argv);
    // Fără ele Qt.labs.settings nu-și găsește calea pe Android; înainte de orice QSettings.
    QCoreApplication::setOrganizationName(QStringLiteral("Una"));
    QCoreApplication::setOrganizationDomain(QStringLiteral("una.md"));
    QCoreApplication::setApplicationName(QStringLiteral("UnaTicket"));

    AppLog appLog;

    // Ordinea contează: serviciile se declară înaintea motorului QML, ca să fie distruse după el.
    TranslationManager translationManager;
    SmartOneFiscal smartOneFiscal;
    SmartOnePrinter smartOnePrinter;
    FiscalController fiscalController(&smartOneFiscal, &smartOnePrinter);
    FiscalReprint fiscalReprint;
    SmartOnePos smartOnePos;
    CardPayment cardPayment(&smartOnePos, &smartOnePrinter);
    SafeArea safeArea;
    SystemTheme systemTheme;
    Haptics haptics;
    GaraClient garaClient(&appLog);
    NetworkWatch networkWatch;
    SaleHistory saleHistory;

    // Bonul fiscal al fiecărei vânzări: numărul lui îl știe doar acest aparat (istoricul îl arată).
    QObject::connect(&fiscalController, &FiscalController::finished, &saleHistory,
                     [&saleHistory, &fiscalController](int saleId, bool ok, const QString &message) {
                         if (fiscalController.required())
                             saleHistory.noteFiscal(saleId, fiscalController.documentNumber(), ok, message);
                     });
    // Și bonurile reluate singure la pornire (fără `finished`): altfel istoricul nu află de ele.
    QObject::connect(&fiscalController, &FiscalController::settled, &saleHistory,
                     [&saleHistory, &fiscalController](int saleId, const QString &document,
                                                       bool printed, const QString &message) {
                         if (fiscalController.required())
                             saleHistory.noteFiscal(saleId, document, printed, message);
                     });

    QObject::connect(&smartOnePrinter, &SmartOnePrinter::printFinished, &appLog,
                     [&appLog](bool ok, const QString &reason, const QString &tag, const QString &) {
                         if (!ok)
                             appLog.report(QStringLiteral("APP_PRINT_SMARTONE"), tag, 0, reason);
                     });

    int exitCode = 0;
    {
        QQmlApplicationEngine engine;
        engine.addImportPath(QStringLiteral("qrc:/"));
        translationManager.setEngine(&engine);

        QQmlContext *ctx = engine.rootContext();
        ctx->setContextProperty(QStringLiteral("appVersion"), appVersionText());
        ctx->setContextProperty(QStringLiteral("translationManager"), &translationManager);
        ctx->setContextProperty(QStringLiteral("smartOnePrinter"), &smartOnePrinter);
        ctx->setContextProperty(QStringLiteral("fiscal"), &fiscalController);
        ctx->setContextProperty(QStringLiteral("fiscalReprint"), &fiscalReprint);
        ctx->setContextProperty(QStringLiteral("card"), &cardPayment);
        ctx->setContextProperty(QStringLiteral("safeArea"), &safeArea);
        ctx->setContextProperty(QStringLiteral("systemTheme"), &systemTheme);
        ctx->setContextProperty(QStringLiteral("haptics"), &haptics);
        ctx->setContextProperty(QStringLiteral("appLog"), &appLog);
        ctx->setContextProperty(QStringLiteral("gara"), &garaClient);
        ctx->setContextProperty(QStringLiteral("network"), &networkWatch);
        ctx->setContextProperty(QStringLiteral("saleLog"), &saleHistory);

        const QUrl url(QStringLiteral("qrc:/main.qml"));
        QObject::connect(
            &engine,
            &QQmlApplicationEngine::objectCreated,
            &app,
            [url](QObject *obj, const QUrl &objUrl) {
                if (!obj && url == objUrl)
                    QCoreApplication::exit(-1);
            },
            Qt::QueuedConnection);
        engine.load(url);

        // Abia acum există fereastra reală din care SafeArea citește insets-urile.
        for (QObject *root : engine.rootObjects()) {
            if (auto *window = qobject_cast<QWindow *>(root)) {
                safeArea.attachTo(window);
                if (auto *quick = qobject_cast<QQuickWindow *>(window))
                    new KeyboardDismiss(quick);     // copilul ferestrei, pleacă odată cu ea
#ifdef Q_OS_ANDROID
                // Splash-ul Android e sticky (manifest): pleacă abia după primul cadru QML,
                // altfel între ele se vede o clipă fundalul alb și suprafața neagră.
                if (auto *quick = qobject_cast<QQuickWindow *>(window)) {
                    QObject::connect(quick, &QQuickWindow::frameSwapped, &app, [] {
                        static bool hidden = false;
                        if (!hidden) {
                            hidden = true;
                            QtAndroid::hideSplashScreen(150);
                        }
                    }, Qt::QueuedConnection);
                }
#endif
                break;
            }
        }

        exitCode = app.exec();
    }

    return exitCode;
}
