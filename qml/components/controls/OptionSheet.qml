import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"

// Lista de variante care urcă de jos (setări). options: [{ text, value }], current: valoarea
// aleasă acum. Atingerea unei variante o trimite prin chosen() și închide lista.
Drawer {
    id: root

    property string title: ""
    property var options: []
    property var current

    signal chosen(var value)

    // numerele (mărimea textului) pot veni din setări ca text: le comparăm ca numere
    function same(a, b) {
        if (typeof a === "number")
            return Math.abs(a - Number(b)) < 0.001
        return a === b
    }

    edge: Qt.BottomEdge
    dragMargin: 0           // nu se deschide trăgând de marginea ecranului
    modal: true
    padding: 0
    width: ApplicationWindow.window ? ApplicationWindow.window.width : 360
    height: column.implicitHeight + 12 + safeArea.bottom

    Overlay.modal: Rectangle { color: "#66000000" }

    background: Rectangle {
        color: Theme.surface
        radius: 20

        // doar colțurile de sus rotunjite
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.radius
            color: parent.color
        }
    }

    ColumnLayout {
        id: column

        width: root.availableWidth
        spacing: 0

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            Layout.preferredWidth: 36
            Layout.preferredHeight: 4
            radius: 2
            color: Theme.border
        }

        Label {
            text: root.title
            font.pixelSize: 17 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            Layout.leftMargin: 20
            Layout.topMargin: 14
            Layout.bottomMargin: 6
        }

        Repeater {
            model: root.options

            delegate: Item {
                id: option

                readonly property bool selected: root.same(modelData.value, root.current)

                Layout.fillWidth: true
                implicitHeight: 56

                Label {
                    anchors.left: parent.left
                    anchors.leftMargin: 20
                    anchors.right: mark.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.text
                    font.pixelSize: 16 * Theme.fontScale
                    font.bold: option.selected
                    color: option.selected ? Theme.primary : Theme.textPrimary
                    elide: Text.ElideRight
                }

                Rectangle {
                    id: mark

                    anchors.right: parent.right
                    anchors.rightMargin: 20
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    radius: 13
                    color: Theme.primary
                    visible: option.selected

                    Image {
                        anchors.centerIn: parent
                        source: "qrc:/icons/check.png"
                        width: 16
                        height: 16
                        sourceSize.width: 32
                        sourceSize.height: 32
                        smooth: true
                    }
                }

                TouchArea {
                    anchors.fill: parent
                    onClicked: {
                        root.chosen(modelData.value)
                        root.close()
                    }
                }
            }
        }
    }
}
