import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../theme"
import "../../components/controls" as Components

// O pastilă de filtru: ziua sau starea din istoric. Aleasă = plină.
Rectangle {
    id: root

    property string text: ""
    property bool checked: false
    property string iconSource: ""

    signal clicked()

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 34
    radius: 17
    color: root.checked ? Theme.primary : Theme.surface
    border.color: root.checked ? Theme.primary : Theme.border

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 6

        Image {
            visible: root.iconSource !== "" && !root.checked
            source: root.iconSource
            width: 16
            height: 16
            sourceSize.width: 32
            sourceSize.height: 32
            anchors.verticalCenter: parent.verticalCenter
        }

        Label {
            text: root.text
            font.pixelSize: 13 * Theme.fontScale
            font.bold: root.checked
            color: root.checked ? "white" : Theme.textPrimary
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Components.TouchArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
