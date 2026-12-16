import QtQuick 2.15

Item {
    id: root

    property color color: "black"

    signal clicked()

    implicitWidth: 24
    implicitHeight: 24

    Item {
        anchors.fill: parent
        opacity: touchArea.pressed ? 0.45 : 1
        Behavior on opacity { NumberAnimation { duration: touchArea.pressed ? 0 : 140 } }

        Rectangle {
            x: 6; y: root.height / 2 - height / 2
            width: 12; height: 2.4; radius: 1.2
            color: root.color
            transformOrigin: Item.Left
            rotation: -35
        }
        Rectangle {
            x: 6; y: root.height / 2 - height / 2
            width: 12; height: 2.4; radius: 1.2
            color: root.color
            transformOrigin: Item.Left
            rotation: 35
        }
    }

    MouseArea {
        id: touchArea
        anchors.fill: parent
        anchors.margins: -10
        onClicked: root.clicked()
    }
}
