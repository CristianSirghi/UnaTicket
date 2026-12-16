#ifndef SYSTEMTHEME_H
#define SYSTEMTHEME_H

#include <QObject>
#include <QTimer>

// Tema telefonului (deschisă/întunecată). Qt 5.15 n-o expune, deci se citește nativ: Android 10+,
// iOS 13+, Windows; în rest e mereu deschisă.
class SystemTheme : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool dark READ dark NOTIFY darkChanged)

public:
    explicit SystemTheme(QObject *parent = nullptr);

    bool dark() const { return m_dark; }

public slots:
    void refresh();

signals:
    void darkChanged();

private:
    bool m_dark = false;
    QTimer m_poll;
};

#endif // SYSTEMTHEME_H
