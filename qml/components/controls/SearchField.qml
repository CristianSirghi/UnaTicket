import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../theme"

// Câmp de căutare: lupă în stânga, „×” în dreapta cât timp are text.
FormField {
    id: root

    iconSource: "qrc:/icons/search.png"
    trailingSpace: root.displayText !== "" ? 34 : 0
    inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase

    Item {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 48
        visible: root.displayText !== ""

        Image {
            anchors.centerIn: parent
            source: "qrc:/icons/clear.png"
            width: 20
            height: 20
            sourceSize.width: 40
            sourceSize.height: 40
            smooth: true
            opacity: clearArea.pressed ? 0.45 : 1
        }

        MouseArea {
            id: clearArea

            anchors.fill: parent
            onClicked: root.clear()
        }
    }
}
