import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components
import "../../Gara.js" as Gara

// Destinațiile vândute des pe acest aparat, ca plăci mari: o atingere și ești la curse.
// Fără titlu deasupra (economisim loc); se ascund cât timp casierul caută.
GridLayout {
    id: root

    // [{ id, denumire, urmatoarea, intarzie }]
    property var destinations: []
    property bool today: true

    signal chosen(var destination)

    columns: 2
    rowSpacing: 8
    columnSpacing: 8
    visible: root.destinations.length > 0

    Repeater {
        model: root.destinations

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: 62
            radius: 12
            color: Theme.surface
            border.color: Theme.border

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 10
                spacing: 2

                Item { Layout.fillHeight: true }

                Label {
                    text: Gara.placeName(modelData.denumire)
                    font.pixelSize: 15 * Theme.fontScale
                    font.bold: true
                    color: modelData.urmatoarea ? Theme.textPrimary : Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: modelData.urmatoarea ? (modelData.intarzie === true ? qsTr("Late, %1") : qsTr("next %1")).arg(modelData.urmatoarea)
                                               : (root.today ? qsTr("no more departures today")
                                                             : qsTr("no departures"))
                    font.pixelSize: 12 * Theme.fontScale
                    color: modelData.intarzie === true ? Theme.warning : Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Item { Layout.fillHeight: true }
            }

            Components.TouchArea {
                anchors.fill: parent
                onClicked: root.chosen(modelData)
            }
        }
    }
}
