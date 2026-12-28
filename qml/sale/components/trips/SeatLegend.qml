import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"

// Legenda de sub schema locurilor: ce înseamnă fiecare culoare. Pe un rând, sau pe două dacă nu
// încape (rusa, textul mare): altfel ar lăți toată pagina peste marginea ecranului.
Item {
    id: root

    readonly property var entries: [
        { text: qsTr("free"), fill: Theme.seatFree, line: Theme.seatFreeLine },
        { text: qsTr("selected"), fill: Theme.seatChosen, line: Theme.seatChosenLine },
        { text: qsTr("reserved"), fill: Theme.seatReserved, line: Theme.seatReservedLine },
        { text: qsTr("taken"), fill: Theme.seatTaken, line: Theme.seatTakenLine }
    ]
    // pătratul și spațiile dintre cele patru, pe lângă text
    readonly property real oneRow: metrics.advanceWidth + 4 * 19 + 3 * 16 + 4

    implicitHeight: grid.implicitHeight

    TextMetrics {
        id: metrics

        font.pixelSize: 12 * Theme.fontScale
        text: root.entries.map(function (e) { return e.text }).join("")
    }

    GridLayout {
        id: grid

        anchors.horizontalCenter: parent.horizontalCenter
        columns: root.oneRow <= root.width ? 4 : 2
        columnSpacing: 16
        rowSpacing: 4

        Repeater {
            model: root.entries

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
}
