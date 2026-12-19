import QtQuick 2.15
import "../../theme"

// „Trimite jurnalul”: ultima parte din jurnalul aplicației (unaticket.log) urcă pe server
// (comanda jurnal_aplicatie), ca problemele să se poată citi fără cablu. Fără ecran propriu:
// rândul din MainSetting arată stateText / stateColor, ca la biletul de probă.
Item {
    id: root

    // cât din jurnal: ultimele ~300 KB ajung pentru câteva zile de lucru
    readonly property int maxBytes: 300 * 1024

    // "" | "busy" | "ok" | textul erorii
    property string sendState: ""
    property int requestId: 0

    readonly property bool busy: root.sendState === "busy"
    readonly property string stateText: root.sendState === "busy" ? qsTr("Sending…")
                                      : root.sendState === "ok" ? qsTr("Sent")
                                      : root.sendState !== "" ? root.sendState
                                      : !gara.loggedIn ? qsTr("Log in first") : ""
    readonly property color stateColor: root.sendState === "ok" ? Theme.success
                                      : (root.sendState === "" || root.busy) ? Theme.textSecondary
                                      : Theme.danger

    function send() {
        if (root.busy || !gara.loggedIn)
            return
        root.sendState = "busy"
        console.warn("[Jurnal] trimis pe server din Setari")
        root.requestId = gara.post("jurnal_aplicatie", { text: appLog.tail(root.maxBytes) })
    }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            root.requestId = 0
            root.sendState = ok ? "ok" : (message !== "" ? message : qsTr("The log was not sent."))
            if (ok)
                clearTimer.restart()
        }
    }

    Timer {
        id: clearTimer

        interval: 4000
        onTriggered: if (root.sendState === "ok") root.sendState = ""
    }
}
