import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"

// Întrebare cu două butoane, în mijlocul ecranului: „Anulează” și acțiunea.
// danger: butonul acțiunii e roșu. accepted() vine doar la apăsarea acțiunii.
Popup {
    id: root

    property string title: ""
    property string text: ""
    property string acceptText: qsTr("OK")
    property bool danger: false

    signal accepted()

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(parent ? parent.width - 48 : 320, 360)
    modal: true
    dim: true
    padding: 22

    Overlay.modal: Rectangle { color: "#66000000" }

    background: Rectangle {
        radius: 18
        color: Theme.surface
    }

    TextMetrics {
        id: acceptMetrics

        font.pixelSize: 16 * Theme.fontScale
        font.bold: true
        text: root.acceptText
    }

    contentItem: ColumnLayout {
        spacing: 0

        Label {
            text: root.title
            visible: root.title !== ""
            font.pixelSize: 19 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Label {
            text: root.text
            visible: root.text !== ""
            font.pixelSize: 15 * Theme.fontScale
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.topMargin: 8
        }

        // unul lângă altul; dacă textul acțiunii nu încape pe jumătate, unul sub altul
        GridLayout {
            columns: acceptMetrics.advanceWidth + 24 <= (root.availableWidth - 10) / 2 ? 2 : 1
            rowSpacing: 10
            columnSpacing: 10
            Layout.fillWidth: true
            Layout.topMargin: 22

            PrimaryButton {
                text: qsTr("Cancel")
                secondary: true
                implicitHeight: 48
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                onClicked: root.close()
            }

            PrimaryButton {
                text: root.acceptText
                danger: root.danger
                implicitHeight: 48
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                onClicked: {
                    root.close()
                    root.accepted()
                }
            }
        }
    }
}
