import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../theme"
import "../components/controls" as Components

// Verifică ce vede aplicația pe terminal: serviciul fiscal (8080), POS-ul de card (8888) și
// imprimanta SmartOne. Nu emite niciun bon fiscal: biletul de test iese pe imprimanta nefiscală.
Page {
    id: root

    signal backRequested()

    // "" = în verificare, "ok", "fail"
    property string fiscalState: ""
    property string posState: ""
    property string printState: ""

    function checkAll() {
        root.fiscalState = ""
        root.posState = ""
        smartOneClient.probeFiscalService()
        smartOneClient.probePosService()
        smartOnePrinter.probe()
    }

    function testTicket() {
        var now = new Date()
        return [
            "T|BILET DE TEST",
            "C|UnaTicket " + appVersion,
            "C|" + Qt.formatDateTime(now, "dd.MM.yyyy HH:mm"),
            "L|",
            "B|Intrare: Adult",
            "L|Pret: 0.00 lei",
            "L|",
            "S|Nu este document fiscal"
        ].join("\n")
    }

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: qsTr("Terminal check")
        onBackRequested: root.backRequested()
    }

    Component.onCompleted: checkAll()

    Connections {
        target: smartOneClient

        function onFiscalServiceProbed(available) { root.fiscalState = available ? "ok" : "fail" }
        function onPosServiceProbed(available) { root.posState = available ? "ok" : "fail" }
    }

    Connections {
        target: smartOnePrinter

        function onPrintFinished(ok, reason) {
            root.printState = ok ? qsTr("Printed") : reason
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        StatusRow {
            label: qsTr("Fiscal service (8080)")
            status: root.fiscalState
        }

        StatusRow {
            label: qsTr("Card terminal (8888)")
            status: root.posState
        }

        StatusRow {
            label: qsTr("SmartOne printer")
            status: smartOnePrinter.available ? "ok" : "fail"
        }

        Label {
            visible: !smartOnePrinter.terminal
            text: qsTr("This device is not a SmartOne terminal.")
            color: Theme.warning
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Item { Layout.fillHeight: true }

        Label {
            visible: root.printState !== ""
            text: root.printState
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Button {
            text: qsTr("Print a test ticket")
            enabled: smartOnePrinter.available
            Layout.fillWidth: true
            onClicked: {
                root.printState = qsTr("Printing…")
                smartOnePrinter.printDocument(root.testTicket(), "test")
            }
        }

        Button {
            text: qsTr("Check again")
            Layout.fillWidth: true
            Layout.bottomMargin: safeArea.bottom
            onClicked: root.checkAll()
        }
    }

    component StatusRow: Rectangle {
        id: row

        property string label: ""
        property string status: ""

        Layout.fillWidth: true
        implicitHeight: 56
        radius: 12
        color: Theme.surface
        border.color: Theme.border

        Label {
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: row.label
            font.pixelSize: 15 * Theme.fontScale
            color: Theme.textPrimary
        }

        Label {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: row.status === "ok" ? qsTr("Available")
                : row.status === "fail" ? qsTr("Unavailable")
                : qsTr("Checking…")
            font.bold: true
            color: row.status === "ok" ? Theme.success
                 : row.status === "fail" ? Theme.danger
                 : Theme.textSecondary
        }
    }
}
