#ifndef FISCALREPRINT_H
#define FISCALREPRINT_H

#include <QObject>
#include <QString>

class SmartOneFiscal;

// Retipărirea unui bon fiscal deja emis, din istoric, expusă în QML ca `fiscalReprint`.
//
// /print_check cu numărul documentului, ca la UNARetail. Nu creează un document nou (raportul Z
// nu se schimbă), dar bonul iese identic, fără „COPIE”: Fiscal Core 1.4.6-md n-are copie de bon
// (/check_copy dă 404; verificat pe terminal, 19.12.2026). Doar pe aparatul care a emis bonul.
//
// Are clientul fiscal al lui: răspunsurile tipăririi nu se amestecă cu bonul unei vânzări.
class FiscalReprint : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    explicit FiscalReprint(QObject *parent = nullptr);

    bool busy() const { return !m_document.isEmpty(); }

    Q_INVOKABLE void reprint(const QString &documentNumber);

signals:
    void busyChanged();
    void finished(const QString &documentNumber, bool ok, const QString &message);

private:
    void done(bool ok, const QString &message);

    SmartOneFiscal *m_client = nullptr;
    QString m_document;
};

#endif // FISCALREPRINT_H
