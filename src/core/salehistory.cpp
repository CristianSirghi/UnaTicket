#include "salehistory.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QSaveFile>
#include <QStandardPaths>
#include <algorithm>

namespace {

// Mai mult decât arată calendarul istoricului (30 de zile calendaristice): o vânzare care se mai
// vede, dar cu bonul șters de aici, ar părea fără bon și i s-ar putea emite al doilea.
const qint64 kKeepMs = 40LL * 24 * 60 * 60 * 1000;
const QString kCreated = QStringLiteral("creat");

QString filePath()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    return dir + QStringLiteral("/sale_history.json");
}

} // namespace

SaleHistory::SaleHistory(QObject *parent)
    : QObject(parent)
{
    load();
    prune();
}

void SaleHistory::note(const QString &opId, const QVariantMap &fields)
{
    if (opId.isEmpty())
        return;
    QJsonObject entry = m_attempts.value(opId).toObject();
    if (!entry.contains(kCreated))
        entry[kCreated] = QDateTime::currentMSecsSinceEpoch();
    for (auto it = fields.cbegin(); it != fields.cend(); ++it)
        entry[it.key()] = QJsonValue::fromVariant(it.value());
    entry[QStringLiteral("op_id")] = opId;
    m_attempts[opId] = entry;
    save();
}

QVariantList SaleHistory::attempts(const QString &day) const
{
    const QDate date = QDate::fromString(day, QStringLiteral("dd.MM.yyyy"));
    QList<QVariantMap> list;
    for (auto it = m_attempts.constBegin(); it != m_attempts.constEnd(); ++it) {
        const QVariantMap e = it.value().toObject().toVariantMap();
        const QDateTime at = QDateTime::fromMSecsSinceEpoch(e.value(kCreated).toLongLong());
        if (at.date() == date)
            list.append(e);
    }
    std::sort(list.begin(), list.end(), [](const QVariantMap &a, const QVariantMap &b) {
        return a.value(kCreated).toLongLong() > b.value(kCreated).toLongLong();
    });
    QVariantList out;
    for (const QVariantMap &e : qAsConst(list))
        out.append(e);
    return out;
}

QVariantMap SaleHistory::fiscalFor(int saleId) const
{
    return m_fiscal.value(QString::number(saleId)).toObject().toVariantMap();
}

void SaleHistory::noteFiscal(int saleId, const QString &document, bool printed, const QString &message)
{
    if (saleId <= 0)
        return;
    QJsonObject entry = m_fiscal.value(QString::number(saleId)).toObject();
    entry[kCreated] = QDateTime::currentMSecsSinceEpoch();
    // la o reluare documentul rămâne cel emis prima dată
    if (!document.isEmpty())
        entry[QStringLiteral("document")] = document;
    entry[QStringLiteral("tiparit")] = printed;
    entry[QStringLiteral("mesaj")] = message;
    m_fiscal[QString::number(saleId)] = entry;
    save();
}

void SaleHistory::load()
{
    QFile file(filePath());
    if (!file.open(QIODevice::ReadOnly))
        return;
    const QJsonObject root = QJsonDocument::fromJson(file.readAll()).object();
    m_attempts = root.value(QStringLiteral("incercari")).toObject();
    m_fiscal = root.value(QStringLiteral("bonuri")).toObject();
}

void SaleHistory::save()
{
    QJsonObject root;
    root[QStringLiteral("incercari")] = m_attempts;
    root[QStringLiteral("bonuri")] = m_fiscal;
    QSaveFile file(filePath());
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(root).toJson(QJsonDocument::Compact));
        if (!file.commit())
            qWarning("[Istoric] nu s-a putut salva jurnalul local");
    }
    ++m_revision;
    emit changed();
}

void SaleHistory::prune()
{
    const qint64 oldest = QDateTime::currentMSecsSinceEpoch() - kKeepMs;
    bool removed = false;
    for (QJsonObject *map : { &m_attempts, &m_fiscal }) {
        for (auto it = map->begin(); it != map->end();) {
            if (it.value().toObject().value(kCreated).toVariant().toLongLong() < oldest) {
                it = map->erase(it);
                removed = true;
            } else {
                ++it;
            }
        }
    }
    if (removed)
        save();
}
