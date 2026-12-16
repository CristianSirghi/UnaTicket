#include <QMarginsF>

class QWindow;

QMarginsF platformSafeAreaInsets(QWindow *)
{
    return QMarginsF();
}

void platformSetDarkAppearance(QWindow *, bool)
{
}
