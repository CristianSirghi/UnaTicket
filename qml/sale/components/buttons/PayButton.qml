import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components

// Butonul unei metode de plată: iconiță albă și text, pe albastru. Numerar și Card au aceeași
// mărime: pagina le pune unul lângă altul, pe jumătăți egale.
Rectangle {
    id: root

    property string text: ""
    property url iconSource: ""
    property bool busy: false

    signal clicked()

    implicitHeight: 58
    radius: 12
    color: Theme.primary
    opacity: root.enabled ? 1 : 0.45

    RowLayout {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - 20)
        spacing: 8
        visible: !root.busy

        Image {
            source: root.iconSource
            sourceSize.width: 48
            sourceSize.height: 48
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            smooth: true
        }

        Label {
            text: root.text
            font.pixelSize: 16 * Theme.fontScale
            font.bold: true
            color: "white"
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }

    BusyIndicator {
        anchors.centerIn: parent
        visible: root.busy
        running: root.busy
        width: 32
        height: 32
    }

    Components.TouchArea {
        anchors.fill: parent
        enabled: root.enabled && !root.busy
        onClicked: root.clicked()
    }
}
