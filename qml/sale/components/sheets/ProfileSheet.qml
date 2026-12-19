import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components

// Meniul casierului (atingerea avatarului din capul paginii): cine e, pe ce casă și aparat,
// apoi vânzările lui, setările și ieșirea. Fiecare rând închide meniul și dă semnalul lui.
Drawer {
    id: root

    signal historyRequested()
    signal settingsRequested()
    signal logoutRequested()

    readonly property var items: [
        { text: qsTr("My sales"), icon: "qrc:/icons/receipt.png", action: "history", danger: false },
        { text: qsTr("Settings"), icon: "qrc:/icons/settings.png", action: "settings", danger: false },
        { text: qsTr("Log out"), icon: "qrc:/icons/logout.png", action: "logout", danger: true }
    ]

    function run(action) {
        root.close()
        if (action === "history")
            root.historyRequested()
        else if (action === "settings")
            root.settingsRequested()
        else
            root.logoutRequested()
    }

    edge: Qt.BottomEdge
    dragMargin: 0
    modal: true
    padding: 0
    width: ApplicationWindow.window ? ApplicationWindow.window.width : 360
    height: column.implicitHeight + 16 + safeArea.bottom

    Overlay.modal: Rectangle { color: "#66000000" }

    background: Rectangle {
        color: Theme.surface
        radius: 20

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.radius
            color: parent.color
        }
    }

    ColumnLayout {
        id: column

        width: root.availableWidth
        spacing: 0

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            Layout.preferredWidth: 36
            Layout.preferredHeight: 4
            radius: 2
            color: Theme.border
        }

        RowLayout {
            spacing: 12
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 16
            Layout.bottomMargin: 8

            Rectangle {
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                radius: 24
                color: Theme.primary

                Label {
                    anchors.centerIn: parent
                    text: gara.cashierName.length > 0 ? gara.cashierName.charAt(0).toUpperCase() : "?"
                    color: "white"
                    font.pixelSize: 20 * Theme.fontScale
                    font.bold: true
                }
            }

            ColumnLayout {
                spacing: 2
                Layout.fillWidth: true

                Label {
                    text: gara.cashierName
                    font.pixelSize: 17 * Theme.fontScale
                    font.bold: true
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: gara.deviceName !== ""
                          ? qsTr("casa %1 · device %2").arg(gara.casa).arg(gara.deviceName)
                          : qsTr("casa %1").arg(gara.casa)
                    font.pixelSize: 13 * Theme.fontScale
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        Repeater {
            model: root.items

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 56

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    height: 1
                    color: Theme.border
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    spacing: 14

                    Image {
                        source: modelData.icon
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        sourceSize.width: 48
                        sourceSize.height: 48
                        smooth: true
                    }

                    Label {
                        text: modelData.text
                        font.pixelSize: 16 * Theme.fontScale
                        color: modelData.danger ? Theme.danger : Theme.textPrimary
                        Layout.fillWidth: true
                    }

                    Image {
                        visible: !modelData.danger
                        source: "qrc:/icons/chevron.png"
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        sourceSize.width: 32
                        sourceSize.height: 32
                        smooth: true
                    }
                }

                Components.TouchArea {
                    anchors.fill: parent
                    onClicked: root.run(modelData.action)
                }
            }
        }
    }
}
