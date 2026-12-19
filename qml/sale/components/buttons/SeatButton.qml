import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../../theme"
import "../../../components/controls" as Components

// Un loc din schemă: liber (alb), ales (verde), rezervat (roșu deschis), ocupat sau nevândabil
// (gri-albastru). Culorile sunt în Theme (seat*). Rezervatul e doar afișaj: ca ocupatul, nu se atinge.
Rectangle {
    id: root

    property int number: 0
    property bool free: true
    property bool chosen: false
    property bool reserved: false

    signal clicked()

    radius: 9
    color: root.chosen ? Theme.seatChosen
         : root.free ? Theme.seatFree
         : root.reserved ? Theme.seatReserved : Theme.seatTaken
    border.color: root.chosen ? Theme.seatChosenLine
                : root.free ? Theme.seatFreeLine
                : root.reserved ? Theme.seatReservedLine : Theme.seatTakenLine
    border.width: 1

    Label {
        anchors.centerIn: parent
        text: root.number
        font.pixelSize: Math.min(17 * Theme.fontScale, root.height * 0.42)
        font.bold: root.free || root.reserved
        color: root.chosen ? Theme.seatChosenText
             : root.free ? Theme.seatFreeText
             : root.reserved ? Theme.seatReservedText : Theme.seatTakenText
    }

    Components.TouchArea {
        anchors.fill: parent
        enabled: root.free
        onClicked: root.clicked()
    }
}
