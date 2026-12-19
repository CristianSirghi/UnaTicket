#include "networkwatch.h"

#include <QAbstractSocket>
#include <QHostAddress>
#include <QNetworkAddressEntry>
#include <QNetworkInterface>

namespace {

// Wi-Fi-ul care cade se vede în câteva secunde; citirea interfețelor e ieftină.
const int kPollMs = 3000;

bool hasNetwork()
{
    const auto interfaces = QNetworkInterface::allInterfaces();
    for (const QNetworkInterface &iface : interfaces) {
        const auto flags = iface.flags();
        if (!(flags & QNetworkInterface::IsUp) || !(flags & QNetworkInterface::IsRunning)
            || (flags & QNetworkInterface::IsLoopBack))
            continue;
        const auto entries = iface.addressEntries();
        for (const QNetworkAddressEntry &entry : entries) {
            const QHostAddress ip = entry.ip();
            // IPv6 link-local (fe80::) există și fără rețea; contează o adresă primită de la rețea
            if (ip.protocol() == QAbstractSocket::IPv4Protocol || !ip.isLinkLocal())
                return true;
        }
    }
    return false;
}

} // namespace

NetworkWatch::NetworkWatch(QObject *parent)
    : QObject(parent)
{
    m_poll.setInterval(kPollMs);
    connect(&m_poll, &QTimer::timeout, this, &NetworkWatch::refresh);
    m_poll.start();
    refresh();
}

void NetworkWatch::refresh()
{
    const bool now = hasNetwork();
    if (now == m_online)
        return;
    m_online = now;
    qInfo("[Retea] %s", now ? "conectat" : "fara retea");
    emit onlineChanged();
}
