import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../Gara.js" as Gara

// După vânzare (sau la retipărirea unui bilet rămas netipărit): biletele se tipăresc
// pe rând, iar serverul află ce a ieșit pe hârtie (PRINTS) și ce nu (T0BILET_ERR).
Page {
    id: root

    // {suma, primit, rest, bilete: [{cod, loc, suma, text}]}
    property var result: ({})
    property bool reprint: false

    property var tickets: root.result.bilete || []
    property int printIndex: -1
    property var printed: []
    property var failed: []
    property string printStatus: ""
    property string serverError: ""
    property int confirmReq: 0
    property int errorReq: 0

    readonly property bool printing: root.printIndex >= 0 && root.printIndex < root.tickets.length
    readonly property bool hasPrinter: smartOnePrinter.terminal

    signal newSaleRequested()

    function startPrinting(list) {
        root.printed = []
        root.failed = []
        root.serverError = ""
        root.queue = list
        root.printIndex = -1
        root.printNext()
    }

    property var queue: []

    function printNext() {
        root.printIndex += 1
        if (root.printIndex >= root.queue.length) {
            root.printIndex = -1
            root.finishPrinting()
            return
        }
        var t = root.queue[root.printIndex]
        if (!t.text) {
            root.failed = root.failed.concat([t.cod])
            root.printStatus = qsTr("Ticket %1 has no text to print.").arg(t.cod)
            root.printNext()
            return
        }
        root.printStatus = qsTr("Printing ticket %1 of %2…").arg(root.printIndex + 1).arg(root.queue.length)
        smartOnePrinter.printDocument(Gara.ticketDocument(t.text), "bilet:" + t.cod)
    }

    function finishPrinting() {
        if (root.printed.length > 0)
            root.confirmReq = gara.post("vanzare_tiparit", { coduri: root.printed.join(",") })
        if (root.failed.length > 0)
            root.errorReq = gara.post("vanzare_eroare_tipar", { coduri: root.failed.join(",") })
        root.printStatus = root.failed.length === 0
            ? qsTr("Printed.")
            : qsTr("%1 ticket(s) did not print. Check the paper and reprint.").arg(root.failed.length)
    }

    function failedTickets() {
        var out = []
        for (var i = 0; i < root.tickets.length; ++i)
            if (root.failed.indexOf(root.tickets[i].cod) >= 0)
                out.push(root.tickets[i])
        return out
    }

    Component.onCompleted: {
        if (root.hasPrinter)
            root.startPrinting(root.tickets)
        else
            root.printStatus = qsTr("No printer on this device: the ticket is only shown below.")
    }

    Connections {
        target: smartOnePrinter

        function onPrintFinished(ok, reason, tag) {
            if (!root.printing || tag !== "bilet:" + root.queue[root.printIndex].cod)
                return
            var cod = root.queue[root.printIndex].cod
            if (ok)
                root.printed = root.printed.concat([cod])
            else {
                root.failed = root.failed.concat([cod])
                root.printStatus = reason
            }
            root.printNext()
        }
    }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.confirmReq && requestId !== root.errorReq)
                return
            if (!ok)
                root.serverError = message
        }
    }

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: root.reprint ? qsTr("Reprint") : qsTr("Sale complete")
        onBackRequested: {
            if (!root.printing)
                root.newSaleRequested()
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 24 + safeArea.bottom
        clip: true

        ColumnLayout {
            id: col

            x: 16
            width: parent.width - 32
            spacing: 10

            // Restul: primul lucru pe care îl caută casierul.
            Rectangle {
                visible: !root.reprint
                Layout.fillWidth: true
                implicitHeight: 96
                radius: 14
                color: Theme.surface
                border.color: Theme.border

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: qsTr("Change")
                        color: Theme.textSecondary
                    }

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Gara.money(root.result.rest)
                        font.pixelSize: 34 * Theme.fontScale
                        font.bold: true
                        color: Theme.success
                    }
                }
            }

            Label {
                visible: !root.reprint
                text: qsTr("Paid %1, received %2").arg(Gara.money(root.result.suma)).arg(Gara.money(root.result.primit))
                color: Theme.textSecondary
                Layout.alignment: Qt.AlignHCenter
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                BusyIndicator {
                    visible: root.printing
                    running: root.printing
                    implicitWidth: 28
                    implicitHeight: 28
                }

                Label {
                    text: root.printStatus
                    color: root.failed.length > 0 ? Theme.danger : Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Label {
                visible: root.serverError !== ""
                text: qsTr("The server did not record the printing: %1").arg(root.serverError)
                color: Theme.warning
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Components.PrimaryButton {
                visible: root.hasPrinter && !root.printing && root.failed.length > 0
                text: qsTr("Reprint failed tickets")
                Layout.fillWidth: true
                onClicked: root.startPrinting(root.failedTickets())
            }

            Components.PrimaryButton {
                text: root.reprint ? qsTr("Back to sale") : qsTr("New sale")
                enabled: !root.printing
                secondary: root.failed.length > 0
                Layout.fillWidth: true
                onClicked: root.newSaleRequested()
            }

            // Textul biletelor, cum iese pe hârtie.
            Repeater {
                model: root.tickets

                delegate: Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: preview.implicitHeight + 24
                    radius: 10
                    color: "white"
                    border.color: Theme.border

                    Label {
                        id: preview

                        anchors.fill: parent
                        anchors.margins: 12
                        text: Gara.ticketPreview(modelData.text)
                        // biletul e aranjat pe coloane: font cu lățime fixă
                        // (pe Android nu există Courier New, ar cădea pe unul proporțional)
                        font.family: Qt.platform.os === "android" ? "Droid Sans Mono" : "Courier New"
                        font.pixelSize: 12
                        color: "black"
                        wrapMode: Text.NoWrap
                    }
                }
            }
        }
    }
}
