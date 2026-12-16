#ifndef HAPTICS_H
#define HAPTICS_H

#include <QElapsedTimer>
#include <QObject>

// Vibrații scurte cu înțeles fix; în afara Android nu fac nimic.
//   reject() - acțiune refuzată (ora trecută, produs oprit, comandă blocată, PIN greșit)
//   error()  - ceva a eșuat și trebuie observat chiar cu telefonul în buzunar (bonul de bucătărie)
//   tick()   - confirmare discretă (comanda a plecat)
class Haptics : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)

public:
    explicit Haptics(QObject *parent = nullptr);

    bool enabled() const { return m_enabled; }
    void setEnabled(bool on);

    Q_INVOKABLE void reject();
    Q_INVOKABLE void error();
    Q_INVOKABLE void tick();

signals:
    void enabledChanged();

private:
    // Mai multe imprimante pot pica deodată: o singură vibrație, nu una pe bon.
    static bool throttled(QElapsedTimer &last, qint64 ms);

    bool m_enabled = true;
    QElapsedTimer m_lastReject;
    QElapsedTimer m_lastError;
    QElapsedTimer m_lastTick;
};

#endif // HAPTICS_H
