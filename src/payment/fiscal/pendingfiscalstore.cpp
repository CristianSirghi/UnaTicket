#include "pendingfiscalstore.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QStandardPaths>

QString PendingFiscalStore::filePath()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    return dir + QStringLiteral("/pending_fiscal.json");
}

bool PendingFiscalStore::save(const PendingFiscal &data)
{
    QJsonObject obj;
    obj[QStringLiteral("saleId")] = data.saleId;
    obj[QStringLiteral("docNumber")] = data.docNumber;
    obj[QStringLiteral("sentNumber")] = data.sentNumber;
    obj[QStringLiteral("rejected")] = data.rejected;
    obj[QStringLiteral("payType")] = data.payType;
    obj[QStringLiteral("total")] = data.total;
    obj[QStringLiteral("received")] = data.received;
    obj[QStringLiteral("change")] = data.change;
    obj[QStringLiteral("documentNumber")] = data.documentNumber;
    obj[QStringLiteral("employeeName")] = data.employeeName;
    obj[QStringLiteral("department")] = data.department;
    obj[QStringLiteral("timestamp")] = data.timestamp.isEmpty()
        ? QDateTime::currentDateTime().toString(Qt::ISODate)
        : data.timestamp;
    obj[QStringLiteral("lines")] = QJsonArray::fromVariantList(data.lines);

    const QByteArray json = QJsonDocument(obj).toJson(QJsonDocument::Compact);

    // QSaveFile: fișierul e mereu ori complet vechi, ori complet nou, nicio clipă lipsă.
    QSaveFile f(filePath());
    if (!f.open(QIODevice::WriteOnly))
        return false;
    f.write(json);
    return f.commit();
}

bool PendingFiscalStore::load(PendingFiscal &out)
{
    QFile f(filePath());
    if (!f.open(QIODevice::ReadOnly))
        return false;

    const QByteArray raw = f.readAll();
    f.close();

    QJsonParseError err {};
    const QJsonDocument doc = QJsonDocument::fromJson(raw, &err);
    if (err.error != QJsonParseError::NoError || !doc.isObject())
        return false;

    const QJsonObject obj = doc.object();
    out.saleId = obj.value(QStringLiteral("saleId")).toInt(-1);
    out.docNumber = obj.value(QStringLiteral("docNumber")).toInt(-1);
    // Fișier din versiunea veche: nu se știe dacă a plecat, deci se consideră trimis.
    out.sentNumber = obj.value(QStringLiteral("sentNumber")).toInt(out.docNumber);
    out.rejected = obj.value(QStringLiteral("rejected")).toBool();
    out.payType = obj.value(QStringLiteral("payType")).toString();
    out.total = obj.value(QStringLiteral("total")).toDouble();
    out.received = obj.value(QStringLiteral("received")).toDouble();
    out.change = obj.value(QStringLiteral("change")).toDouble();
    out.documentNumber = obj.value(QStringLiteral("documentNumber")).toString();
    out.employeeName = obj.value(QStringLiteral("employeeName")).toString();
    out.department = obj.value(QStringLiteral("department")).toString();
    out.timestamp = obj.value(QStringLiteral("timestamp")).toString();
    out.lines = obj.value(QStringLiteral("lines")).toArray().toVariantList();

    return out.isValid();
}

bool PendingFiscalStore::exists()
{
    return QFile::exists(filePath());
}

void PendingFiscalStore::remove()
{
    QFile::remove(filePath());
}
