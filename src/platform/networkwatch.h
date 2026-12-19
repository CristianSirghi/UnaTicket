#ifndef NETWORKWATCH_H
#define NETWORKWATCH_H

#include <QObject>
#include <QTimer>

// Are aparatul o rețea (Wi-Fi sau cablu, cu adresă)? Expus în QML ca `network`.
// Fără rețea nu se vinde: locurile și plata cu cardul au nevoie de server și de bancă.
// Se citesc interfețele, nu Android: merge la fel pe PC și nu cere permisiuni. Nu spune dacă
// internetul merge cu adevărat (Wi-Fi fără internet arată „online”); de aceea plata cu cardul
// mai întreabă o dată serverul (GaraClient::ping).
class NetworkWatch : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool online READ online NOTIFY onlineChanged)

public:
    explicit NetworkWatch(QObject *parent = nullptr);

    bool online() const { return m_online; }

public slots:
    void refresh();

signals:
    void onlineChanged();

private:
    bool m_online = true;
    QTimer m_poll;
};

#endif // NETWORKWATCH_H
