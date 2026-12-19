import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components

// Filtrul după stare: o bară în patru părți egale, cu numărul deasupra și numele dedesubt.
// Partea aleasă e plină; numărul celor „de rezolvat” e portocaliu, al celor eșuate roșu.
Rectangle {
    id: root

    // [{ kind, label, count }]
    property var tabs: []
    property string current: "all"

    signal chosen(string kind)

    implicitHeight: 54 * Theme.fontScale
    radius: 14
    color: Theme.surface
    border.color: Theme.border

    RowLayout {
        anchors.fill: parent
        anchors.margins: 3
        spacing: 3

        Repeater {
            model: root.tabs

            Rectangle {
                readonly property bool active: root.current === modelData.kind
                readonly property color countColor: active ? "white"
                    : modelData.kind === "problem" && modelData.count > 0 ? Theme.warning
                    : modelData.kind === "failed" && modelData.count > 0 ? Theme.danger
                    : Theme.textPrimary

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                radius: 11
                color: active ? Theme.primary : "transparent"

                Column {
                    anchors.centerIn: parent
                    spacing: 0

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.count
                        font.pixelSize: 16 * Theme.fontScale
                        font.bold: true
                        color: parent.parent.countColor
                    }

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.label
                        font.pixelSize: 12 * Theme.fontScale
                        color: parent.parent.active ? "white" : Theme.textSecondary
                    }
                }

                Components.TouchArea {
                    anchors.fill: parent
                    onClicked: root.chosen(modelData.kind)
                }
            }
        }
    }
}
