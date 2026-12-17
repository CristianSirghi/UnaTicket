import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components

// Un rând de setare: iconiță albă pe pătrat albastru, nume, valoarea curentă, săgeată.
Item {
    id: row

    property url icon: ""
    property string text: ""
    property string value: ""
    property color valueColor: Theme.textSecondary
    property bool showChevron: true

    signal clicked()

    Layout.fillWidth: true
    implicitHeight: 60
    opacity: row.enabled ? 1 : 0.6

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 12
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            radius: 9
            color: Theme.primary

            Image {
                anchors.centerIn: parent
                source: row.icon
                width: 20
                height: 20
                sourceSize.width: 40
                sourceSize.height: 40
                smooth: true
            }
        }

        Label {
            text: row.text
            font.pixelSize: 16 * Theme.fontScale
            color: Theme.textPrimary
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Label {
            text: row.value
            font.pixelSize: 14 * Theme.fontScale
            color: row.valueColor
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignRight
            Layout.maximumWidth: row.width * 0.42
        }

        Image {
            visible: row.showChevron
            source: "qrc:/icons/chevron.png"
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            sourceSize.width: 36
            sourceSize.height: 36
            smooth: true
        }
    }

    Components.TouchArea {
        anchors.fill: parent
        enabled: row.enabled
        onClicked: row.clicked()
    }
}
