import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"

// Un bilet al vânzării, în detaliu: locul, suma, de câte ori s-a tipărit și butonul lui.
// Netipărit: „Tipărește” (plin); tipărit: „Retipărește”; returnat: fără buton.
Item {
    id: root

    // {cod, loc, suma, tipariri, activ}
    property var ticket: ({})
    property bool busy: false
    property bool blocked: false

    signal printRequested(string code)

    readonly property bool unprinted: root.ticket.activ && root.ticket.tipariri === 0

    implicitHeight: 58

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: Theme.border
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 10
        spacing: 10

        ColumnLayout {
            spacing: 1
            Layout.fillWidth: true

            Label {
                text: qsTr("Seat %1").arg(root.ticket.loc) + " · " + Number(root.ticket.suma || 0).toFixed(2)
                font.pixelSize: 15 * Theme.fontScale
                font.bold: true
                color: root.ticket.activ ? Theme.textPrimary : Theme.textSecondary
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Label {
                text: !root.ticket.activ ? qsTr("returned or cancelled")
                    : root.ticket.tipariri === 0 ? qsTr("not printed")
                    : root.ticket.tipariri === 1 ? qsTr("printed")
                    : qsTr("printed %1 times").arg(root.ticket.tipariri)
                font.pixelSize: 12 * Theme.fontScale
                color: root.unprinted ? Theme.warning : Theme.textSecondary
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        Button {
            id: button

            visible: root.ticket.activ === true
            enabled: !root.blocked
            // aceeași lățime pe toate rândurile, ca butoanele să stea unul sub altul; nu crește cu
            // textul, că ar acoperi suma
            Layout.preferredWidth: 128
            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            text: root.busy ? qsTr("Printing…") : root.unprinted ? qsTr("Print") : qsTr("Reprint")
            font.pixelSize: 13 * Theme.fontScale
            onClicked: root.printRequested(root.ticket.cod)

            background: Rectangle {
                implicitHeight: 38
                radius: 10
                color: root.unprinted ? Theme.primary : "transparent"
                border.color: root.unprinted ? Theme.primary : Theme.border
                opacity: button.enabled ? (button.pressed ? 0.7 : 1) : 0.45
            }

            contentItem: Label {
                text: button.text
                font: button.font
                color: root.unprinted ? "white" : Theme.primary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
