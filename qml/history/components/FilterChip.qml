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

    implicitWidth: label.implicitWidth + (row.hasIcon ? 22 : 0) + 24
    implicitHeight: 34
    radius: 17
    color: root.checked ? Theme.primary : Theme.surface
    border.color: root.checked ? Theme.primary : Theme.border

    Row {
        id: row

        readonly property bool hasIcon: root.iconSource !== "" && !root.checked

        anchors.centerIn: parent
        spacing: 6

        Image {
            // la text mare iconul face loc numelui
            visible: row.hasIcon && label.implicitWidth + 22 + 16 <= root.width
            source: root.iconSource
            width: 16
            height: 16
            sourceSize.width: 32
            sourceSize.height: 32
            anchors.verticalCenter: parent.verticalCenter
        }

        Label {
            id: label

            width: Math.min(implicitWidth, root.width - 16)
            elide: Text.ElideRight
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
