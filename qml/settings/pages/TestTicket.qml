import QtQuick 2.15
import "../../theme"

// Biletul de probă: un bilet nefiscal pe imprimanta SmartOne, ca să verifici hârtia și
// imprimanta. Fără ecran propriu: rândul din MainSetting arată stateText / stateColor.
Item {
    id: root

    // "" | "busy" | "ok" | textul erorii
    property string printState: ""

    readonly property bool available: smartOnePrinter.terminal
    readonly property bool busy: root.printState === "busy"
    readonly property string stateText: root.printState === "busy" ? qsTr("Printing…")
                                      : root.printState === "ok" ? qsTr("Printed")
                                      : root.printState
    readonly property color stateColor: root.printState === "ok" ? Theme.success
                                      : (root.printState === "" || root.busy) ? Theme.textSecondary
                                      : Theme.danger

    function ticketText() {
        return [
            "T|BILET DE PROBA",
            "C|UnaTicket " + appVersion,
            "C|" + Qt.formatDateTime(new Date(), "dd.MM.yyyy HH:mm"),
            "C|" + gara.deviceName,
            "L|",
            "S|Nu este document fiscal"
        ].join("\n")
    }

    function printTicket() {
        if (root.busy)
            return
        root.printState = "busy"
        smartOnePrinter.printDocument(root.ticketText(), "test")
    }

    Connections {
        target: smartOnePrinter

        function onPrintFinished(ok, reason, tag, document) {
            if (tag !== "test")
                return
            root.printState = ok ? "ok" : (reason !== "" ? reason : qsTr("The ticket was not printed."))
            if (ok)
                clearTimer.restart()
        }
    }

    // „Tipărit” stă câteva secunde, apoi rândul revine la normal
    Timer {
        id: clearTimer

        interval: 3000
        onTriggered: if (root.printState === "ok") root.printState = ""
    }
}
