#include "pendingcardstore.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>

namespace {

QString filePath()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    return dir + QStringLiteral("/pending_card.json");
}

} // namespace

bool PendingCardStore::save(const PendingCard &data)
{
    QJsonObject obj;
    obj[QStringLiteral("payId")] = data.payId;
    obj[QStringLiteral("amount")] = data.amount;
    obj[QStringLiteral("phase")] = data.phase;
    obj[QStringLiteral("rrn")] = data.rrn;
    obj[QStringLiteral("authCode")] = data.authCode;
    obj[QStringLiteral("cardNumber")] = data.cardNumber;
    obj[QStringLiteral("label")] = data.label;
    obj[QStringLiteral("sale")] = QJsonObject::fromVariantMap(data.sale);
    obj[QStringLiteral("reason")] = data.reason;
    obj[QStringLiteral("cancelAttempt")] = data.cancelAttempt;
    obj[QStringLiteral("timestamp")] = data.timestamp.isEmpty()
        ? QDateTime::currentDateTime().toString(Qt::ISODate)
        : data.timestamp;

    const QByteArray json = QJsonDocument(obj).toJson(QJsonDocument::Compact);

    // Temp + rename: fișierul final e ori complet vechi, ori complet nou.
    const QString target = filePath();
    const QString tmp = target + QStringLiteral(".tmp");
    QFile f(tmp);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return false;
    if (f.write(json) != json.size()) {
        f.close();
        f.remove();
        return false;
    }
    f.flush();
    f.close();
    if (QFile::exists(target))
        QFile::remove(target);
    return QFile::rename(tmp, target);
}

bool PendingCardStore::load(PendingCard &out)
{
    QFile f(filePath());
    if (!f.open(QIODevice::ReadOnly))
        return false;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    f.close();
    if (!doc.isObject())
        return false;

    const QJsonObject obj = doc.object();
    out.payId = obj.value(QStringLiteral("payId")).toString();
    out.amount = obj.value(QStringLiteral("amount")).toDouble();
    out.phase = obj.value(QStringLiteral("phase")).toString();
    out.rrn = obj.value(QStringLiteral("rrn")).toString();
    out.authCode = obj.value(QStringLiteral("authCode")).toString();
    out.cardNumber = obj.value(QStringLiteral("cardNumber")).toString();
    out.label = obj.value(QStringLiteral("label")).toString();
    out.sale = obj.value(QStringLiteral("sale")).toObject().toVariantMap();
    out.reason = obj.value(QStringLiteral("reason")).toString();
    out.cancelAttempt = obj.value(QStringLiteral("cancelAttempt")).toInt();
    out.timestamp = obj.value(QStringLiteral("timestamp")).toString();
    return out.isValid();
}

void PendingCardStore::remove()
{
    QFile::remove(filePath());
}
