import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../theme"

// Butonul principal al unui ecran. busy: arată rotița și nu mai primește apăsări.
// secondary: alb cu chenar; danger: roșu.
Rectangle {
    id: root

    property string text: ""
    property bool busy: false
    property bool secondary: false
    // roșu: pentru acțiuni care nu se pot desface ușor (ieșirea din cont)
    property bool danger: false

    signal clicked()

    implicitHeight: 52
    radius: 12
    color: root.secondary ? Theme.surface : (root.danger ? Theme.danger : Theme.primary)
    border.color: root.secondary ? Theme.border : "transparent"
    opacity: root.enabled ? 1 : 0.45

    Label {
        anchors.centerIn: parent
        // nu iese din buton: un text prea lung se termină cu „…”
        width: Math.min(implicitWidth, root.width - 24)
        elide: Text.ElideRight
        visible: !root.busy
        text: root.text
        font.pixelSize: 16 * Theme.fontScale
        font.bold: true
        color: root.secondary ? Theme.textPrimary : "white"
    }

    BusyIndicator {
        anchors.centerIn: parent
        visible: root.busy
        running: root.busy
        width: 32
        height: 32
    }

    TouchArea {
        anchors.fill: parent
        enabled: root.enabled && !root.busy
        onClicked: root.clicked()
    }
}
