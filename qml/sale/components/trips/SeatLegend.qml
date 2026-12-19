import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"

// Legenda de sub schema locurilor: ce înseamnă fiecare culoare.
RowLayout {
    spacing: 16

    Repeater {
        model: [
            { text: qsTr("free"), fill: Theme.seatFree, line: Theme.seatFreeLine },
            { text: qsTr("selected"), fill: Theme.seatChosen, line: Theme.seatChosenLine },
            { text: qsTr("reserved"), fill: Theme.seatReserved, line: Theme.seatReservedLine },
            { text: qsTr("taken"), fill: Theme.seatTaken, line: Theme.seatTakenLine }
        ]

        RowLayout {
            spacing: 5

            Rectangle {
                Layout.preferredWidth: 14
                Layout.preferredHeight: 14
                radius: 4
                color: modelData.fill
                border.color: modelData.line
            }

            Label {
                text: modelData.text
                font.pixelSize: 12 * Theme.fontScale
                color: Theme.textSecondary
            }
        }
    }
}
