#pragma once

#include <QObject>
#include <QPointF>
#include <QPointer>

class QQuickWindow;

// O atingere scurtă în afara câmpului de text care are focusul (un loc gol, o etichetă,
// un buton) ia focusul din câmp și ascunde tastatura, pe toate paginile.
// Atingerea în câmp (și pe ce e în el, ca ochiul parolei) sau pe alt câmp nu schimbă nimic;
// derularea (degetul plimbat) nici ea.
class KeyboardDismiss : public QObject
{
    Q_OBJECT

public:
    explicit KeyboardDismiss(QQuickWindow *window);

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void press(const QPointF &pos);
    void move(const QPointF &pos);
    void release(const QPointF &pos);
    void dismissIfOutside(const QPointF &scenePos);

    QPointer<QQuickWindow> m_window;
    QPointF m_pressPos;
    bool m_tracking = false;
};
