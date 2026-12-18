#include "smartoneresponse.h"

#include <QCoreApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>

#include <limits>

bool SmartOneResponse::serviceMissing(QNetworkReply *reply)
{
    const QNetworkReply::NetworkError err = reply->error();
    return err == QNetworkReply::ConnectionRefusedError
        || err == QNetworkReply::HostNotFoundError;
}

SmartOneResponse::PrintResult SmartOneResponse::print(const QByteArray &response)
{
    QJsonParseError perr {};
    const QJsonDocument doc = QJsonDocument::fromJson(response, &perr);
    if (perr.error != QJsonParseError::NoError || doc.isNull()) {
        return { false, QCoreApplication::translate("SmartOneFiscal", "Invalid response while printing the receipt.") };
    }

    const QJsonObject rootObj = doc.object();
    const QJsonObject dataObj = rootObj.value(QStringLiteral("data")).toObject();

    const int printStatus = dataObj.value(QStringLiteral("printStatus"))
                                .toInt(std::numeric_limits<int>::min());
    const int errorCode = dataObj.value(QStringLiteral("errorCode"))
                              .toInt(rootObj.value(QStringLiteral("errorCode")).toInt(0));
    const QString statusMsg = dataObj.value(QStringLiteral("statusMessage")).toString();
    const QString errorText = dataObj.value(QStringLiteral("errorText")).toString();
    const QString messageStr = rootObj.value(QStringLiteral("message")).toString(
        dataObj.value(QStringLiteral("message")).toString());

    QString reason = statusMsg;
    if (reason.isEmpty())
        reason = errorText;
    if (reason.isEmpty())
        reason = messageStr;

    const bool explicitError = (errorCode > 0)
        || rootObj.value(QStringLiteral("error")).toBool(false)
        || dataObj.value(QStringLiteral("error")).toBool(false)
        || statusMsg.contains(QLatin1String("no paper"), Qt::CaseInsensitive)
        || statusMsg.contains(QLatin1String("fara hartie"), Qt::CaseInsensitive)
        || errorText.contains(QLatin1String("no paper"), Qt::CaseInsensitive)
        || errorText.contains(QLatin1String("fara hartie"), Qt::CaseInsensitive);

    const bool okRoot = rootObj.value(QStringLiteral("ok")).toBool(false)
        || rootObj.value(QStringLiteral("success")).toBool(false);
    const bool okData = dataObj.value(QStringLiteral("ok")).toBool(false)
        || dataObj.value(QStringLiteral("success")).toBool(false)
        || dataObj.value(QStringLiteral("printed")).toBool(false);
    const bool statusOK = (printStatus == 1) || (printStatus == 0);
    const bool messageOK = (messageStr.compare(QLatin1String("OK"), Qt::CaseInsensitive) == 0);
    const bool hasDoc = !dataObj.value(QStringLiteral("document_number")).toString().trimmed().isEmpty();

    if (explicitError) {
        return { false, reason.trimmed().isEmpty()
            ? QCoreApplication::translate("SmartOneFiscal", "Printing the receipt failed - check the paper roll.") : reason.trimmed() };
    }

    if (okRoot || okData || statusOK || messageOK || (hasDoc && reason.trimmed().isEmpty()))
        return { true, QString() };

    return { false, reason.trimmed().isEmpty()
        ? QCoreApplication::translate("SmartOneFiscal", "Printing the receipt failed - check the paper roll.") : reason.trimmed() };
}
