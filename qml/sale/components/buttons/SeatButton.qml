import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../../theme"
import "../../../components/controls" as Components

// Un loc din schemă: liber (alb), ales (albastru), rezervat (portocaliu), ocupat sau nevândabil
// (gri). Rezervatul e doar afișaj: ca și ocupatul, nu se atinge.
Rectangle {
    id: root

    property int number: 0
    property bool free: true
    property bool chosen: false
    property bool reserved: false

    signal clicked()

    radius: 9
    color: root.chosen ? Theme.primary
         : root.free ? Theme.surface
         : root.reserved ? Theme.reservedFill : Theme.border
    border.color: root.chosen ? Theme.primary
                : root.free ? Theme.textSecondary
                : root.reserved ? Theme.warning : Theme.border
    border.width: (root.free || root.reserved) && !root.chosen ? 1 : 0

    Label {
        anchors.centerIn: parent
        text: root.number
        font.pixelSize: Math.min(17 * Theme.fontScale, root.height * 0.42)
        font.bold: root.free
        color: root.chosen ? "white"
             : root.free ? Theme.textPrimary
             : root.reserved ? Theme.warning : Theme.textSecondary
        opacity: root.free || root.chosen || root.reserved ? 1 : 0.7
    }

    Components.TouchArea {
        anchors.fill: parent
        enabled: root.free
        onClicked: root.clicked()
    }
}
