#ifndef APPLOG_H
#define APPLOG_H

#include <QDateTime>
#include <QMutex>
#include <QObject>
#include <QSet>
#include <QString>
#include <QStringList>
#include <QVariantList>

class AppLog : public QObject
{
    Q_OBJECT

public:
    explicit AppLog(QObject *parent = nullptr);
    ~AppLog() override;

    void event(const QString &category, const QString &text);

    void report(const QString &action, const QString &operation, int nrComand,
                const QString &message, bool writeLocal = true);

    QVariantList takePending(int max);
    void markSent(const QStringList &ids);
    void sendFailed();

    static bool isRefusal(const QString &error);

    void setCashier(int oficiant);

    void leaveForeground();

    QString filePath() const { return m_path; }

    Q_INVOKABLE QString tail(int maxBytes) const;

private:
    static void messageHandler(QtMsgType type, const QMessageLogContext &context,
                               const QString &message);
    void writeLine(const QString &line);
    void writeEvent(const QString &key, const QString &line);
    void flushRepeat();
    void checkPreviousRun();
    void enterForeground();
    void enqueue(const QString &action, const QString &operation, int nrComand,
                 const QString &message, const QString &time);
    void loadQueue();
    void saveQueue();

    QString m_path;
    QString m_markerPath;
    QString m_queuePath;
    int m_oficiant = 0;
    QString m_lastEvent;
    int m_repeat = 0;
    QVariantList m_queue;
    QSet<QString> m_inFlight;
    QDateTime m_inFlightSince;
    QMutex m_mutex;
    QtMessageHandler m_previousHandler = nullptr;
};

#endif // APPLOG_H
