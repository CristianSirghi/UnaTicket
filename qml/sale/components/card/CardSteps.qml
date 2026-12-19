import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"

// Pașii plății cu cardul: terminalul, vânzarea pe server, bonul și biletele. Cei dinainte de
// `current` sunt gata, `current` e în lucru (sau eșuat, cu `failed`), cei de după așteaptă.
ColumnLayout {
    id: root

    property int current: 0
    property bool failed: false

    readonly property var labels: [
        qsTr("Payment on the terminal"),
        qsTr("Sale recorded on the server"),
        qsTr("Fiscal receipt and tickets")
    ]

    spacing: 12

    Repeater {
        model: root.labels

        RowLayout {
            readonly property bool done: index < root.current
            readonly property bool active: index === root.current

            spacing: 12
            Layout.fillWidth: true

            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 13
                color: parent.done ? Theme.success
                                   : (parent.active && root.failed ? Theme.danger : "transparent")
                border.width: parent.done || (parent.active && root.failed) ? 0 : 2
                border.color: parent.active ? Theme.primary : Theme.border

                Image {
                    anchors.centerIn: parent
                    visible: parent.parent.done
                    source: "qrc:/icons/check.png"
                    width: 16
                    height: 16
                    sourceSize.width: 32
                    sourceSize.height: 32
                    smooth: true
                }

                Label {
                    anchors.centerIn: parent
                    visible: !parent.parent.done && parent.parent.active && root.failed
                    text: "!"
                    color: "white"
                    font.bold: true
                }

                BusyIndicator {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    visible: parent.parent.active && !root.failed
                    running: visible
                }
            }

            Label {
                text: modelData
                color: parent.active ? Theme.textPrimary : Theme.textSecondary
                font.bold: parent.active
                font.pixelSize: 15 * Theme.fontScale
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
