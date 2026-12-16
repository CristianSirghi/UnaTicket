#include "safearea.h"

#include <QGuiApplication>
#include <QScreen>
#include <QTimer>
#include <QWindow>

QMarginsF platformSafeAreaInsets(QWindow *window);
void platformSetDarkAppearance(QWindow *window, bool dark);

SafeArea::SafeArea(QObject *parent)
    : QObject(parent)
{
    connect(qGuiApp, &QGuiApplication::applicationStateChanged, this,
            [this](Qt::ApplicationState state) {
                if (state == Qt::ApplicationActive)
                    refresh();
            });
}

void SafeArea::attachTo(QWindow *window)
{
    if (m_window == window)
        return;

    if (m_window)
        disconnect(m_window, nullptr, this, nullptr);

    m_window = window;

    if (m_window) {
        connect(m_window, &QWindow::widthChanged, this, &SafeArea::refresh);
        connect(m_window, &QWindow::heightChanged, this, &SafeArea::refresh);
        connect(m_window, &QWindow::screenChanged, this, &SafeArea::refresh);
    }

    refresh();

    // La atașare vederea nativă poate să nu fie încă în fereastră (insets 0), iar Qt 5.15 nu
    // anunță schimbarea safe area; deci se mai citește o dată după ce se așază.
    QTimer::singleShot(300, this, &SafeArea::refresh);
    QTimer::singleShot(1500, this, &SafeArea::refresh);
}

void SafeArea::setDarkAppearance(bool dark)
{
    m_dark = dark;
    platformSetDarkAppearance(m_window, m_dark);
}

void SafeArea::refresh()
{
    platformSetDarkAppearance(m_window, m_dark);

    const QMarginsF next = m_window ? platformSafeAreaInsets(m_window) : QMarginsF();
    if (next == m_margins)
        return;
    m_margins = next;
    emit changed();
}
