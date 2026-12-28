#ifndef SALEHISTORY_H
#define SALEHISTORY_H

#include <QJsonObject>
#include <QObject>
#include <QVariantList>
#include <QVariantMap>

// Jurnalul local al vânzărilor (QML: `saleLog`): doar ce serverul nu știe.
// - încercările după op_id: plata cu cardul refuzată sau anulată nu ajunge niciodată la server,
//   iar o vânzare trimisă fără legătură nu lasă urme acolo;
// - bonul fiscal după id-ul vânzării: numărul lui e în memoria fiscală a acestui aparat, iar
//   baza gării nu are coloană pentru el.
// Istoricul (pagina „Vânzările mele”) îl pune lângă lista serverului. Se păstrează 40 de
// zile, mai mult decât arată calendarul istoricului (30).
class SaleHistory : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int revision READ revision NOTIFY changed)

public:
    explicit SaleHistory(QObject *parent = nullptr);

    int revision() const { return m_revision; }

    // Completează încercarea op_id cu câmpurile date (stare, mesaj, suma, dest, ...).
    Q_INVOKABLE void note(const QString &opId, const QVariantMap &fields);
    // Încercările făcute în ziua dată (DD.MM.YYYY), cele mai noi primele.
    Q_INVOKABLE QVariantList attempts(const QString &day) const;
    // Bonul fiscal al vânzării: {document, tiparit, mesaj}; gol dacă nu se știe.
    Q_INVOKABLE QVariantMap fiscalFor(int saleId) const;

    void noteFiscal(int saleId, const QString &document, bool printed, const QString &message);

signals:
    void changed();

private:
    void load();
    void save();
    void prune();

    QJsonObject m_attempts;
    QJsonObject m_fiscal;
    int m_revision = 0;
};

#endif // SALEHISTORY_H
