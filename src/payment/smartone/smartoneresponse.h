#ifndef SMARTONERESPONSE_H
#define SMARTONERESPONSE_H

#include <QByteArray>
#include <QString>

class QNetworkReply;

// Citirea răspunsurilor bridge-urilor SmartOne, fără rețea și fără stare.
namespace SmartOneResponse {

// Doar erorile de conexiune: un 404/500 dovedește că serviciul există, un timeout doar că e lent.
bool serviceMissing(QNetworkReply *reply);

struct PrintResult
{
    bool ok = false;
    QString reason;
};

// Răspunsul la 8080/print_check. Succes doar cu o confirmare pozitivă (contractul SmartOne,
// invarianta 6): simpla prezență a document_number nu ajunge când vine și un mesaj.
PrintResult print(const QByteArray &response);

} // namespace SmartOneResponse

#endif // SMARTONERESPONSE_H
