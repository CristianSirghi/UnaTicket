#include "fiscalreprint.h"

#include "smartonefiscal.h"

FiscalReprint::FiscalReprint(QObject *parent)
    : QObject(parent)
    , m_client(new SmartOneFiscal(this))
{
    connect(m_client, &SmartOneFiscal::fiscalPrintSuccessful, this, [this]() { done(true, QString()); });
    connect(m_client, &SmartOneFiscal::fiscalPrintFailed, this,
            [this](const QString &reason) { done(false, reason); });
}

void FiscalReprint::reprint(const QString &documentNumber)
{
    const QString doc = documentNumber.trimmed();
    if (busy() || doc.isEmpty())
        return;

    m_document = doc;
    emit busyChanged();
    qWarning("[Fiscal] retiparire din istoric: bonul %s", qPrintable(doc));
    m_client->reprintDocument(doc);
}

void FiscalReprint::done(bool ok, const QString &message)
{
    if (!busy())
        return;

    const QString doc = m_document;
    m_document.clear();
    if (!ok)
        qWarning("[Fiscal] retiparirea bonului %s n-a iesit: %s", qPrintable(doc), qPrintable(message));
    emit busyChanged();
    emit finished(doc, ok, message);
}
