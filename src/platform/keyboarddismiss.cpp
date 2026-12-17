#include "keyboarddismiss.h"

#include <QGuiApplication>
#include <QInputMethod>
#include <QLineF>
#include <QMouseEvent>
#include <QQuickItem>
#include <QQuickWindow>
#include <QStyleHints>
#include <QTimer>
#include <QTouchEvent>

KeyboardDismiss::KeyboardDismiss(QQuickWindow *window)
    : QObject(window)
    , m_window(window)
{
    window->installEventFilter(this);
}

// Doar ascultă: întoarce mereu false, evenimentul merge mai departe la QML neschimbat.
bool KeyboardDismiss::eventFilter(QObject *watched, QEvent *event)
{
    Q_UNUSED(watched)

    switch (event->type()) {
    case QEvent::TouchBegin:
    case QEvent::TouchUpdate:
    case QEvent::TouchEnd: {
        const auto *touch = static_cast<QTouchEvent *>(event);
        const auto &points = touch->touchPoints();
        if (points.size() != 1) {
            m_tracking = false;     // două degete: nu e o atingere simplă
            break;
        }
        const QPointF pos = points.first().pos();
        if (event->type() == QEvent::TouchBegin)
            press(pos);
        else if (event->type() == QEvent::TouchUpdate)
            move(pos);
        else
            release(pos);
        break;
    }
    case QEvent::TouchCancel:
        m_tracking = false;
        break;
    case QEvent::MouseButtonPress:
        press(static_cast<QMouseEvent *>(event)->localPos());
        break;
    case QEvent::MouseMove:
        move(static_cast<QMouseEvent *>(event)->localPos());
        break;
    case QEvent::MouseButtonRelease:
        release(static_cast<QMouseEvent *>(event)->localPos());
        break;
    default:
        break;
    }
    return false;
}

void KeyboardDismiss::press(const QPointF &pos)
{
    m_pressPos = pos;
    m_tracking = true;
}

void KeyboardDismiss::move(const QPointF &pos)
{
    if (m_tracking
        && QLineF(m_pressPos, pos).length() > QGuiApplication::styleHints()->startDragDistance())
        m_tracking = false;
}

void KeyboardDismiss::release(const QPointF &pos)
{
    if (!m_tracking)
        return;
    m_tracking = false;
    // După ce QML a tratat atingerea: dacă ea a mutat focusul în alt câmp, îl lăsăm acolo.
    QTimer::singleShot(0, this, [this, pos] { dismissIfOutside(pos); });
}

void KeyboardDismiss::dismissIfOutside(const QPointF &scenePos)
{
    if (!m_window)
        return;
    QQuickItem *focused = m_window->activeFocusItem();
    if (!focused || !(focused->inherits("QQuickTextInput") || focused->inherits("QQuickTextEdit")))
        return;
    if (focused->contains(focused->mapFromScene(scenePos)))
        return;

    m_window->contentItem()->forceActiveFocus();
    QGuiApplication::inputMethod()->hide();
}
