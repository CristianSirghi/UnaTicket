import QtQuick 2.15
import "../sale/Gara.js" as Gara

// Un bilet din istoric, tipărit din nou: textul de la server („bilet”), imprimanta, apoi serverul
// află că a ieșit (vanzare_tiparit). Câte unul: casierul alege ce bilet îi trebuie.
// Dacă nu iese, serverul nu e anunțat: un bilet deja tipărit nu devine „netipărit” din asta.
QtObject {
    id: root

    // codul biletului în lucru; gol când nu se tipărește nimic
    property string code: ""
    property string error: ""
    property int fetchReq: 0
    property int confirmReq: 0

    readonly property bool busy: root.code !== ""

    signal printed(string code)

    function start(cod) {
        if (root.busy)
            return
        root.error = ""
        if (!smartOnePrinter.terminal) {
            root.error = qsTr("This device has no printer.")
            return
        }
        if (smartOnePrinter.available && !smartOnePrinter.hasPaper()) {
            root.error = qsTr("There is no paper in the printer.")
            return
        }
        root.code = cod
        root.fetchReq = gara.get("bilet", { cod: cod })
    }

    property Connections replies: Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId === root.fetchReq) {
                if (!ok || !data.bilet || !data.bilet.text) {
                    root.error = ok ? qsTr("The ticket has no text to print.") : message
                    root.code = ""
                    return
                }
                smartOnePrinter.printDocument(Gara.ticketDocument(data.bilet.text), "istoric:" + root.code)
            } else if (requestId === root.confirmReq) {
                var cod = root.code
                root.code = ""
                // biletul a ieșit oricum; doar numărătoarea de pe server a rămas în urmă
                if (!ok)
                    root.error = qsTr("The ticket printed, but the server was not told: %1").arg(message)
                root.printed(cod)
            }
        }
    }

    property Connections printer: Connections {
        target: smartOnePrinter

        function onPrintFinished(ok, reason, tag, document) {
            if (tag !== "istoric:" + root.code)
                return
            if (!ok) {
                root.error = smartOnePrinter.available && !smartOnePrinter.hasPaper()
                    ? qsTr("The paper ran out. Put in paper and print again.")
                    : qsTr("The ticket did not print: %1").arg(reason)
                root.code = ""
                return
            }
            root.confirmReq = gara.post("vanzare_tiparit", { coduri: root.code })
        }
    }
}
