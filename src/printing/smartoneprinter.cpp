#include "smartoneprinter.h"

#include <QThread>
#include <QPointer>

#ifdef Q_OS_ANDROID
#include <QtAndroid>
#include <QAndroidJniObject>
#include <QAndroidJniEnvironment>
#endif

namespace {
// Numele clasei Java e un șir: o greșeală se vede abia pe telefon.
const char *kHelper = "md/una/unaticket/PrintHelper";
}

#ifdef Q_OS_ANDROID
namespace {

// Subclasă, nu QThread::create(lambda): lipsește pe kitul Android (fără cxx11_future).
class PrintJob : public QThread
{
public:
    PrintJob(SmartOnePrinter *owner, const QString &document, const QString &tag)
        : m_owner(owner), m_document(document), m_tag(tag) {}

protected:
    void run() override
    {
        // Firul e creat de Qt, deci JNI îl atașează și îl detașează singur.
        QAndroidJniObject jDoc = QAndroidJniObject::fromString(m_document);
        QAndroidJniEnvironment env;
        int code = QAndroidJniObject::callStaticMethod<jint>(
            kHelper, "printDocument",
            "(Ljava/lang/String;)I", jDoc.object<jstring>());
        if (env->ExceptionCheck()) {
            env->ExceptionClear();
            code = -3;
        }

        if (m_owner.isNull())
            return;

        // Cu numele metodei ca șir: forma cu functor depinde de opțiunile de compilare.
        QMetaObject::invokeMethod(m_owner.data(), "reportResult", Qt::QueuedConnection,
                                  Q_ARG(int, code), Q_ARG(QString, m_tag),
                                  Q_ARG(QString, m_document));
    }

private:
    QPointer<SmartOnePrinter> m_owner;
    QString m_document;
    QString m_tag;
};

} // namespace
#endif

SmartOnePrinter::SmartOnePrinter(QObject *parent)
    : QObject(parent)
{
#ifdef Q_OS_ANDROID
    const QString model = QAndroidJniObject::getStaticObjectField(
        "android/os/Build", "MODEL", "Ljava/lang/String;").toString();
    m_smartOneModel = model.toLower().remove(QLatin1Char(' ')).contains(QLatin1String("smartone"));
#endif

    probe();
}

void SmartOnePrinter::probe()
{
#ifdef Q_OS_ANDROID
    bool found = false;
    QAndroidJniEnvironment env;
    found = QAndroidJniObject::callStaticMethod<jboolean>(kHelper, "isAvailable", "()Z");
    if (env->ExceptionCheck()) {
        // Fără ExceptionClear, următoarea cerere JNI ar eșua fără legătură cu cauza.
        env->ExceptionClear();
        found = false;
    }
#else
    const bool found = false;
#endif

    if (found != m_available) {
        m_available = found;
        emit availableChanged();
    }
}

bool SmartOnePrinter::hasPaper()
{
#ifdef Q_OS_ANDROID
    QAndroidJniEnvironment env;
    const bool paper = QAndroidJniObject::callStaticMethod<jboolean>(kHelper, "hasPaper", "()Z");
    if (env->ExceptionCheck()) {
        env->ExceptionClear();
        return false;
    }
    return paper;
#else
    return false;
#endif
}

QString SmartOnePrinter::reasonForCode(int code)
{
    switch (code) {
    case 0:
        return QString();
    case -1:
        return tr("This terminal has no printer.");
    // Valori citite din PosSdkXzy1.2.3.1.aar (javap -constants): 4003 e imprimantă ocupată, nu
    // lipsă de hârtie.
    case -2:
    case 4001: // ERROR_NO_PAPER
        return tr("The printer is out of paper.");
    case 4002: // ERROR_HIGH_TEMP
        return tr("The printer is too hot - try again in a moment.");
    case 4003: // ERROR_BUSY
        return tr("The printer is busy - try again in a moment.");
    case 4004: // ERROR_NO_OPEN
        return tr("The printer isn't ready.");
    case 4005: // fără nume în SDK; date invalide
        return tr("The printer rejected the receipt data.");
    default:
        return tr("Couldn't print (code %1).").arg(code);
    }
}

void SmartOnePrinter::printDocument(const QString &document, const QString &tag)
{
    if (document.isEmpty()) {
        emit printFinished(true, QString(), tag, document);
        return;
    }

#ifdef Q_OS_ANDROID
    PrintJob *job = new PrintJob(this, document, tag);
    connect(job, &QThread::finished, job, &QObject::deleteLater);
    job->start();
#else
    emit printFinished(false, tr("This terminal has no printer."), tag, document);
#endif
}

void SmartOnePrinter::reportResult(int code, const QString &tag, const QString &document)
{
    emit printFinished(code == 0, reasonForCode(code), tag, document);
}
