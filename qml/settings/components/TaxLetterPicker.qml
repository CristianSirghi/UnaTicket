import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components

// Litera TVA de pe bon: literele SmartOne (A 20%, B 8%, C 6%, D 0%), câte o placă fiecare.
RowLayout {
    id: root

    property string current: ""

    signal chosen(string letter)

    spacing: 8

    Repeater {
        model: [
            { letter: "A", rate: "20%" },
            { letter: "B", rate: "8%" },
            { letter: "C", rate: "6%" },
            { letter: "D", rate: "0%" }
        ]

        delegate: Rectangle {
            id: tile

            readonly property bool selected: modelData.letter === root.current

            Layout.fillWidth: true
            implicitHeight: 60
            radius: 12
            color: tile.selected ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.10)
                                 : Theme.surface
            border.width: tile.selected ? 2 : 1
            border.color: tile.selected ? Theme.primary : Theme.border

            Column {
                anchors.centerIn: parent
                spacing: 2

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.letter
                    font.pixelSize: 20 * Theme.fontScale
                    font.bold: true
                    color: tile.selected ? Theme.primary : Theme.textPrimary
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.rate
                    font.pixelSize: 13 * Theme.fontScale
                    color: Theme.textSecondary
                }
            }

            Components.TouchArea {
                anchors.fill: parent
                onClicked: root.chosen(modelData.letter)
            }
        }
    }
}
