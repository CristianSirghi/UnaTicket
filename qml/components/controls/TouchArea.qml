import QtQuick 2.15
import "../../theme"

// Voal desenat, nu parent.opacity: o scriere imperativă ar rupe binding-urile de opacity ale
// butoanelor.
MouseArea {
    id: root

    property bool circular: false
    property real veilRadius: root.circular
        ? Math.min(width, height) / 2
        : ((parent && parent.radius !== undefined) ? parent.radius : 0)
    property color veilColor: Theme.darkMode ? "white" : "black"
    property real veilOpacity: 0.15

    Rectangle {
        anchors.fill: parent
        radius: root.veilRadius
        color: root.veilColor
        opacity: root.pressed ? root.veilOpacity : 0

        Behavior on opacity {
            NumberAnimation { duration: root.pressed ? 0 : 140 }
        }
    }
}
