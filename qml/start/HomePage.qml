import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../theme"
import "../components/controls" as Components

// Ecranul de start.
Page {
    id: root

    signal sellRequested()
    signal terminalRequested()
    signal serverRequested()

    background: Rectangle { color: Theme.background }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        anchors.topMargin: 24 + safeArea.top
        spacing: 16

        Label {
            text: "UnaTicket"
            font.pixelSize: 28 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
        }

        Label {
            text: qsTr("Ticket sales")
            font.pixelSize: 16 * Theme.fontScale
            color: Theme.textSecondary
        }

        Item { Layout.fillHeight: true }

        HomeButton {
            text: qsTr("Sell tickets")
            hint: gara.loggedIn ? qsTr("%1 · casa %2").arg(gara.cashierName).arg(gara.casa)
                                : qsTr("Cashier login")
            onClicked: root.sellRequested()
        }

        HomeButton {
            text: qsTr("Terminal check")
            hint: qsTr("Fiscal service, card terminal, printer")
            onClicked: root.terminalRequested()
        }

        HomeButton {
            text: qsTr("Server settings")
            hint: qsTr("Device %1").arg(gara.deviceName)
            onClicked: root.serverRequested()
        }

        Label {
            text: qsTr("Version %1").arg(appVersion)
            font.pixelSize: 12 * Theme.fontScale
            color: Theme.textSecondary
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: safeArea.bottom
        }
    }

    component HomeButton: Rectangle {
        id: button

        property string text: ""
        property string hint: ""

        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 76
        radius: 14
        color: Theme.surface
        border.color: Theme.border
        opacity: enabled ? 1 : 0.5

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 4

            Label {
                text: button.text
                font.pixelSize: 18 * Theme.fontScale
                font.bold: true
                color: Theme.textPrimary
            }

            Label {
                text: button.hint
                font.pixelSize: 13 * Theme.fontScale
                color: Theme.textSecondary
                width: parent.width
                elide: Text.ElideRight
            }
        }

        Components.TouchArea {
            anchors.fill: parent
            enabled: button.enabled
            onClicked: button.clicked()
        }
    }
}
