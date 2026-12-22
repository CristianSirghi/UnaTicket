import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../../theme"
import "../../../components/controls" as Components
import "../../Gara.js" as Gara

// Un rând din lista destinațiilor: numele și ora următoarei plecări;
// fără plecări rămase, rândul e gri și spune asta în locul orei. Când a mai rămas doar o cursă
// căreia i-a trecut ora (dispecerul n-a marcat-o plecată), ora ei apare cu „Întârzie”.
// Rândurile stau pe cardul alb al listei; linia de jos lipsește la ultimul.
Item {
    id: root

    property var destination: ({})
    property bool last: false
    // ziua aleasă e azi: o destinație fără oră înseamnă că totul a plecat deja
    property bool today: true

    readonly property bool gone: !root.destination.urmatoarea

    signal clicked()

    implicitHeight: 52

    Label {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.right: time.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: Gara.placeName(root.destination.denumire)
        font.pixelSize: 16 * Theme.fontScale
        color: root.gone ? Theme.textSecondary : Theme.textPrimary
        elide: Text.ElideRight
    }

    Label {
        id: time

        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        text: root.gone ? (root.today ? qsTr("no more departures today") : qsTr("no departures"))
                        : (root.destination.intarzie === true ? qsTr("Late, %1").arg(root.destination.urmatoarea)
                                                              : root.destination.urmatoarea)
        font.pixelSize: (root.gone ? 12 : 14) * Theme.fontScale
        color: root.destination.intarzie === true ? Theme.warning : Theme.textSecondary
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        height: 1
        color: Theme.border
        visible: !root.last
    }

    Components.TouchArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
