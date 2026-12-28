import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"

// Aparat oprit din registrul de licențe: acoperă toată aplicația, fără să spună de ce.
// Motivul exact se vede în registru, după ID-ul dispozitivului.
Popup {
    id: root

    property bool blocked: false
    property bool checking: false
    property string deviceId: ""
    property string version: ""

    signal recheckRequested()

    parent: Overlay.overlay
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    z: 10
    padding: 24
    topPadding: 24 + safeArea.top
    bottomPadding: 24 + safeArea.bottom
    modal: true
    focus: true
    closePolicy: Popup.NoAutoClose

    onBlockedChanged: {
        if (root.blocked) {
            delay.restart()
        } else {
            delay.stop()
            root.close()
        }
    }
    Component.onCompleted: if (root.blocked) delay.restart()

    // între pagina de plată și rezultat stiva trece o clipă prin altă pagină: nu se arată atunci
    Timer {
        id: delay

        interval: 400
        onTriggered: root.open()
    }

    background: Rectangle {
        color: Theme.background
    }

    contentItem: ColumnLayout {
        spacing: 0

        Item { Layout.fillHeight: true }

        // autobuz în pană: același desen ca pe prima pagină
        Image {
            source: Theme.darkMode ? "qrc:/icons/bus_broken_dark.png" : "qrc:/icons/bus_broken.png"
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(root.availableWidth, 300)
            Layout.preferredHeight: Layout.preferredWidth * 680 / 1130
        }

        Label {
            text: qsTr("App unavailable")
            font.pixelSize: 24 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.topMargin: 28
        }

        Label {
            text: qsTr("This app is not active on this device. Contact the supplier.")
            font.pixelSize: 16 * Theme.fontScale
            lineHeight: 1.2
            color: Theme.textSecondary
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.topMargin: 10
        }

        // se dictează la telefon: după el se găsește aparatul în registru
        Rectangle {
            radius: 14
            color: Theme.surface
            border.color: Theme.border
            implicitHeight: idColumn.implicitHeight + 28
            Layout.fillWidth: true
            Layout.topMargin: 28

            ColumnLayout {
                id: idColumn

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 14
                spacing: 4

                Label {
                    text: qsTr("Device ID")
                    font.pixelSize: 13 * Theme.fontScale
                    color: Theme.textSecondary
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                }

                Label {
                    text: root.deviceId
                    font.pixelSize: 18 * Theme.fontScale
                    font.bold: true
                    font.letterSpacing: 1
                    color: Theme.textPrimary
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WrapAnywhere
                    Layout.fillWidth: true
                }
            }
        }

        Item { Layout.fillHeight: true }

        PrimaryButton {
            text: qsTr("Check again")
            busy: root.checking
            Layout.fillWidth: true
            Layout.topMargin: 16
            onClicked: root.recheckRequested()
        }

        Label {
            text: qsTr("Version %1").arg(root.version)
            font.pixelSize: 13 * Theme.fontScale
            color: Theme.textSecondary
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
            Layout.topMargin: 12
        }
    }
}
