#include "applog.h"

#include "appversion.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QMutexLocker>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUuid>

namespace {

constexpr qint64 kMaxFileSize = 512 * 1024;
constexpr int kMaxQueue = 300;
constexpr int kInFlightTimeoutSec = 120;

AppLog *s_instance = nullptr;

// Un mesaj Qt produs chiar din scrierea în fișier ar reintra în handler.
thread_local bool s_inWrite = false;

QString stamp(const QDateTime &t)
{
    return t.toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"));
}

QString now()
{
    return stamp(QDateTime::currentDateTime());
}

} // namespace

AppLog::AppLog(QObject *parent)
    : QObject(parent)
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
                        + QStringLiteral("/logs");
    QDir().mkpath(dir);
    m_path = dir + QStringLiteral("/unaticket.log");
    m_markerPath = dir + QStringLiteral("/running");
    m_queuePath = dir + QStringLiteral("/pending.json");

    loadQueue();
    checkPreviousRun();
    writeLine(QStringLiteral("%1 [INFO] START versiunea %2").arg(now(), appVersionText()));
    enterForeground();

    connect(qGuiApp, &QGuiApplication::applicationStateChanged, this,
            // Inactive acoperă și ecranul de aplicații recente, de unde Android poate opri fără
            // Suspended.
            [this](Qt::ApplicationState state) {
                if (state == Qt::ApplicationActive)
                    enterForeground();
                else
                    leaveForeground();
            });

    s_instance = this;
    m_previousHandler = qInstallMessageHandler(&AppLog::messageHandler);
}

AppLog::~AppLog()
{
    qInstallMessageHandler(m_previousHandler);
    s_instance = nullptr;

    QMutexLocker lock(&m_mutex);
    flushRepeat();
    writeLine(QStringLiteral("%1 [INFO] STOP").arg(now()));
    QFile::remove(m_markerPath);
}

void AppLog::event(const QString &category, const QString &text)
{
    QMutexLocker lock(&m_mutex);
    QString line = QStringLiteral("%1 [ERROR] %2").arg(now(), category);
    if (m_oficiant > 0)
        line += QStringLiteral(" chelner %1").arg(m_oficiant);
    line += QStringLiteral(" | ") + text;
    writeEvent(category + QLatin1Char('|') + text, line);
}

void AppLog::report(const QString &action, const QString &operation, int nrComand,
                    const QString &message, bool writeLocal)
{
    QMutexLocker lock(&m_mutex);
    if (writeLocal) {
        QString line = QStringLiteral("%1 [ERROR] %2").arg(now(), action);
        if (m_oficiant > 0)
            line += QStringLiteral(" chelner %1").arg(m_oficiant);
        if (nrComand > 0)
            line += QStringLiteral(" comanda %1").arg(nrComand);
        line += QStringLiteral(" | ") + operation + QStringLiteral(": ") + message;
        writeEvent(action + QLatin1Char('|') + operation + QLatin1Char('|')
                       + QString::number(nrComand) + QLatin1Char('|') + message,
                   line);
    }
    enqueue(action, operation, nrComand, message, now());
}

QVariantList AppLog::takePending(int max)
{
    QMutexLocker lock(&m_mutex);
    if (!m_inFlight.isEmpty()
        && m_inFlightSince.secsTo(QDateTime::currentDateTime()) < kInFlightTimeoutSec)
        return QVariantList();

    m_inFlight.clear();
    QVariantList out;
    for (const QVariant &v : qAsConst(m_queue)) {
        if (out.size() >= max)
            break;
        out << v;
        m_inFlight.insert(v.toMap().value(QStringLiteral("id")).toString());
    }
    m_inFlightSince = QDateTime::currentDateTime();
    return out;
}

void AppLog::markSent(const QStringList &ids)
{
    QMutexLocker lock(&m_mutex);
    const QSet<QString> sent(ids.cbegin(), ids.cend());
    for (int i = m_queue.size() - 1; i >= 0; --i) {
        if (sent.contains(m_queue.at(i).toMap().value(QStringLiteral("id")).toString()))
            m_queue.removeAt(i);
    }
    m_inFlight.clear();
    saveQueue();
}

void AppLog::sendFailed()
{
    QMutexLocker lock(&m_mutex);
    m_inFlight.clear();
}

bool AppLog::isRefusal(const QString &error)
{
    // -20000..-20999 = RAISE_APPLICATION_ERROR; ORA-04068, ORA-06550, ORA-02080 = server stricat.
    static const QRegularExpression ora(QStringLiteral("ORA-(\\d{5})"));
    const QRegularExpressionMatch m = ora.match(error);
    if (m.hasMatch())
        return m.captured(1).startsWith(QLatin1String("20"));

    static const QStringList broken = {
        QStringLiteral("restaurant_unreachable"), QStringLiteral("restaurant_not_ready"),
        QStringLiteral("registry_unavailable"), QStringLiteral("set_restaurant_failed")};
    static const QRegularExpression code(QStringLiteral("^[a-z_]+$"));
    return code.match(error).hasMatch() && !broken.contains(error);
}

QString AppLog::tail(int maxBytes) const
{
    QByteArray all;
    for (const QString &path : {m_path + QStringLiteral(".1"), m_path}) {
        QFile file(path);
        if (file.open(QIODevice::ReadOnly))
            all += file.readAll();
    }
    if (all.size() > maxBytes) {
        all = all.right(maxBytes);
        const int nl = all.indexOf('\n');
        if (nl >= 0)
            all = all.mid(nl + 1);
    }
    return QString::fromUtf8(all);
}

void AppLog::setCashier(int oficiant)
{
    QMutexLocker lock(&m_mutex);
    flushRepeat();
    m_oficiant = oficiant;
    writeLine(QStringLiteral("%1 [INFO] LOGIN casier %2").arg(now()).arg(oficiant));
}

void AppLog::leaveForeground()
{
    QFile::remove(m_markerPath);
}

void AppLog::enterForeground()
{
    QFile marker(m_markerPath);
    if (!marker.exists() && marker.open(QIODevice::WriteOnly))
        marker.write(now().toUtf8());
}

void AppLog::checkPreviousRun()
{
    QFile marker(m_markerPath);
    if (!marker.exists())
        return;

    QString started;
    if (marker.open(QIODevice::ReadOnly)) {
        started = QString::fromUtf8(marker.readAll());
        marker.close();
    }
    const QString lastWrite = stamp(QFileInfo(m_path).lastModified());
    const QString text = QStringLiteral("aplicatia s-a inchis neasteptat (in prim-plan din %1, "
                                        "ultima scriere in jurnal %2)").arg(started, lastWrite);
    writeLine(QStringLiteral("%1 [ERROR] APP_CRASH | %2").arg(now(), text));
    enqueue(QStringLiteral("APP_CRASH"), QString(), 0, text, lastWrite);
    marker.remove();
}

void AppLog::enqueue(const QString &action, const QString &operation, int nrComand,
                     const QString &message, const QString &time)
{
    if (!m_queue.isEmpty()) {
        QVariantMap last = m_queue.last().toMap();
        if (last.value(QStringLiteral("action")) == action
            && last.value(QStringLiteral("operation")) == operation
            && last.value(QStringLiteral("nrComand")).toInt() == nrComand
            && last.value(QStringLiteral("message")) == message
            && !m_inFlight.contains(last.value(QStringLiteral("id")).toString())) {
            last.insert(QStringLiteral("repeats"), last.value(QStringLiteral("repeats")).toInt() + 1);
            m_queue.last() = last;
            saveQueue();
            return;
        }
    }

    QVariantMap row;
    row.insert(QStringLiteral("id"), QUuid::createUuid().toString(QUuid::WithoutBraces));
    row.insert(QStringLiteral("time"), time);
    row.insert(QStringLiteral("action"), action);
    row.insert(QStringLiteral("operation"), operation);
    row.insert(QStringLiteral("nrComand"), nrComand);
    row.insert(QStringLiteral("oficiant"), m_oficiant);
    row.insert(QStringLiteral("message"), message.left(1000));
    row.insert(QStringLiteral("repeats"), 0);
    m_queue << row;

    while (m_queue.size() > kMaxQueue)
        m_queue.removeFirst();
    saveQueue();
}

void AppLog::loadQueue()
{
    QFile file(m_queuePath);
    if (file.open(QIODevice::ReadOnly))
        m_queue = QJsonDocument::fromJson(file.readAll()).array().toVariantList();
}

void AppLog::saveQueue()
{
    s_inWrite = true;
    QSaveFile file(m_queuePath);
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(QJsonArray::fromVariantList(m_queue))
                       .toJson(QJsonDocument::Compact));
        file.commit();
    }
    s_inWrite = false;
}

void AppLog::writeEvent(const QString &key, const QString &line)
{
    if (key == m_lastEvent) {
        ++m_repeat;
        return;
    }
    flushRepeat();
    m_lastEvent = key;
    writeLine(line);
}

void AppLog::flushRepeat()
{
    if (m_repeat > 0)
        writeLine(QStringLiteral("%1 [ERROR] (ultima eroare repetata de inca %2 ori)")
                      .arg(now()).arg(m_repeat));
    m_repeat = 0;
    m_lastEvent.clear();
}

void AppLog::writeLine(const QString &line)
{
    s_inWrite = true;

    if (QFileInfo(m_path).size() > kMaxFileSize) {
        const QString old = m_path + QStringLiteral(".1");
        QFile::remove(old);
        QFile::rename(m_path, old);
    }

    QFile file(m_path);
    if (file.open(QIODevice::WriteOnly | QIODevice::Append | QIODevice::Text)) {
        file.write(line.toUtf8());
        file.write("\n");
    }

    s_inWrite = false;
}

void AppLog::messageHandler(QtMsgType type, const QMessageLogContext &context,
                            const QString &message)
{
    AppLog *self = s_instance;
    if (self && !s_inWrite) {
        static const char *const levels[] = {"D", "W", "C", "F", "I"};
        const char *level = (type >= 0 && type <= QtInfoMsg) ? levels[type] : "?";

        QMutexLocker lock(&self->m_mutex);
        self->writeLine(QStringLiteral("%1 [%2] %3").arg(now(), QLatin1String(level), message));
    }

    if (self && self->m_previousHandler)
        self->m_previousHandler(type, context, message);
}
