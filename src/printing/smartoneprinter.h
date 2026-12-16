#ifndef SMARTONEPRINTER_H
#define SMARTONEPRINTER_H

#include <QObject>
#include <QString>

class SmartOnePrinter : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool available READ available NOTIFY availableChanged)

    Q_PROPERTY(bool terminal READ terminal NOTIFY availableChanged)

public:
    explicit SmartOnePrinter(QObject *parent = nullptr);

    bool available() const { return m_available; }
    bool terminal() const { return m_smartOneModel || m_available; }

    Q_INVOKABLE void probe();

    Q_INVOKABLE bool hasPaper();

    // Asincronă: apelul JNI e sincron și durează secunde.
    Q_INVOKABLE void printDocument(const QString &document,
                                   const QString &tag = QString());

private slots:
    void reportResult(int code, const QString &tag, const QString &document);

signals:
    void availableChanged();

    void printFinished(bool ok, const QString &reason, const QString &tag,
                       const QString &document);

private:
    static QString reasonForCode(int code);

    bool m_available = false;
    bool m_smartOneModel = false;
};

#endif // SMARTONEPRINTER_H
