#ifndef SAFEAREA_H
#define SAFEAREA_H

#include <QMarginsF>
#include <QObject>

class QWindow;

// Qt 5.15 nu expune safe area în QML (QWindow n-are safeAreaMargins public). Pe Android/desktop e
// 0.
class SafeArea : public QObject
{
    Q_OBJECT
    Q_PROPERTY(qreal top READ top NOTIFY changed)
    Q_PROPERTY(qreal bottom READ bottom NOTIFY changed)
    Q_PROPERTY(qreal left READ left NOTIFY changed)
    Q_PROPERTY(qreal right READ right NOTIFY changed)

public:
    explicit SafeArea(QObject *parent = nullptr);

    qreal top() const { return m_margins.top(); }
    qreal bottom() const { return m_margins.bottom(); }
    qreal left() const { return m_margins.left(); }
    qreal right() const { return m_margins.right(); }

    void attachTo(QWindow *window);

    // Pe iOS alege culoarea textului din bara de stare (și a tastaturii); în rest nu face nimic.
    Q_INVOKABLE void setDarkAppearance(bool dark);

public slots:
    void refresh();

signals:
    void changed();

private:
    QWindow *m_window = nullptr;
    QMarginsF m_margins;
    bool m_dark = false;
};

#endif // SAFEAREA_H
