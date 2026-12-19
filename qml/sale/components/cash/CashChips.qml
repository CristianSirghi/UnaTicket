import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components
import "../../Cash.js" as Cash

// Sumele care se primesc dintr-o atingere (Cash.quickAmounts): leul următor și bancnotele mai
// mari. Cea egală cu ce scrie pe calculator e marcată.
RowLayout {
    id: root

    property var amounts: []
    // ce scrie acum pe calculator (-1: nimic)
    property real selected: -1

    signal chosen(real amount)

    spacing: 8

    Repeater {
        model: root.amounts

        delegate: Rectangle {
            readonly property bool on: root.selected >= 0 && Cash.cents(modelData) === Cash.cents(root.selected)

            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: 44
            radius: 10
            color: on ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.1) : Theme.surface
            border.width: on ? 2 : 1
            border.color: on ? Theme.primary : Theme.border
            opacity: root.enabled ? 1 : 0.45

            Label {
                anchors.centerIn: parent
                text: String(modelData)
                font.pixelSize: 16 * Theme.fontScale
                font.bold: true
                color: parent.on ? Theme.primary : Theme.textPrimary
            }

            Components.TouchArea {
                anchors.fill: parent
                enabled: root.enabled
                onClicked: root.chosen(modelData)
            }
        }
    }
}
