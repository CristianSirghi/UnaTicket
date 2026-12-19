import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components

// Un rând din lista biletelor: „Locul 7 · Minor · Popescu A. · 27.40”, sau rândul strâns al
// unui grup („11 locuri · 3, 4, 5…”). Atingerea lui deschide datele pasagerului (sau grupul).
// tone: 0 = obișnuit (gri), 1 = cu reducere (albastru, fundal), 2 = lipsesc date (portocaliu).
Item {
    id: root

    property string title: ""
    property string detail: ""
    property int tone: 0
    property string price: ""
    property bool last: false

    signal clicked()

    implicitHeight: Math.max(54, row.implicitHeight + 20)

    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        radius: 8
        visible: root.tone === 1
        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.08)
    }

    RowLayout {
        id: row

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Label {
            text: root.title
            font.pixelSize: 15 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            Layout.alignment: Qt.AlignTop
        }

        Label {
            text: root.detail
            font.pixelSize: 13 * Theme.fontScale
            font.bold: root.tone !== 0
            color: root.tone === 1 ? Theme.primary : (root.tone === 2 ? Theme.warning : Theme.textSecondary)
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
        }

        // „se deschide”: PNG, nu caracterul ›, pe care unele Android-uri nu-l au în font
        Image {
            source: "qrc:/icons/chevron.png"
            sourceSize.width: 32
            sourceSize.height: 32
            smooth: true
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            Layout.alignment: Qt.AlignVCenter
        }

        Label {
            text: root.price
            font.pixelSize: 15 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            Layout.alignment: Qt.AlignTop
        }
    }

    Rectangle {
        visible: !root.last
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        height: 1
        color: Theme.border
    }

    Components.TouchArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
