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

    // același ecran ca în UnaWaiter
    contentItem: Item {
        ColumnLayout {
            anchors.centerIn: parent
            width: Math.min(parent.width - 16, 420)
            spacing: 0

            // semnul exclamării, desenat
            Rectangle {
                radius: 36
                color: "transparent"
                border.width: 4
                border.color: Theme.danger
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 72
                Layout.preferredHeight: 72

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 17
                    width: 6
                    height: 24
                    radius: 3
                    color: Theme.danger
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 47
                    width: 7
                    height: 7
                    radius: 3.5
                    color: Theme.danger
                }
            }

            Label {
                text: qsTr("App unavailable")
                font.pixelSize: 22 * Theme.fontScale
                font.bold: true
                color: Theme.textPrimary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Layout.topMargin: 24
            }

            Label {
                text: qsTr("This app is not active on this device. Contact the supplier.")
                font.pixelSize: 15 * Theme.fontScale
                color: Theme.textPrimary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Layout.topMargin: 10
            }

            // se dictează la telefon: după el se găsește aparatul în registru
            Label {
                text: qsTr("Device ID: %1").arg(root.deviceId)
                font.pixelSize: 12 * Theme.fontScale
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WrapAnywhere
                Layout.fillWidth: true
                Layout.topMargin: 26
            }

            Label {
                text: qsTr("Version %1").arg(root.version)
                font.pixelSize: 12 * Theme.fontScale
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
                Layout.topMargin: 4
            }

            Rectangle {
                radius: 22
                color: "transparent"
                border.width: 1.5
                border.color: Theme.border
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 24
                Layout.preferredWidth: 200
                Layout.preferredHeight: 44

                Label {
                    anchors.centerIn: parent
                    visible: !root.checking
                    text: qsTr("Check again")
                    font.pixelSize: 14 * Theme.fontScale
                    color: Theme.textPrimary
                }

                BusyIndicator {
                    anchors.centerIn: parent
                    visible: root.checking
                    running: root.checking
                    width: 28
                    height: 28
                }

                TouchArea {
                    anchors.fill: parent
                    enabled: !root.checking
                    onClicked: root.recheckRequested()
                }
            }
        }
    }
}
