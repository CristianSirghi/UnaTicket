import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"

// Ce se vede peste o listă cât se încarcă, la eroare sau când e goală.
// Vizibil doar dacă are ce arăta.
Item {
    id: root

    property bool busy: false
    property string error: ""
    property string emptyText: ""
    property bool empty: false

    signal retry()

    visible: root.busy || root.error !== "" || (root.empty && root.emptyText !== "")

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 360)
        spacing: 14

        BusyIndicator {
            visible: root.busy
            running: root.busy
            Layout.alignment: Qt.AlignHCenter
        }

        Label {
            visible: !root.busy
            text: root.error !== "" ? root.error : root.emptyText
            color: root.error !== "" ? Theme.danger : Theme.textSecondary
            font.pixelSize: 15 * Theme.fontScale
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        PrimaryButton {
            visible: !root.busy && root.error !== ""
            text: qsTr("Try again")
            secondary: true
            Layout.preferredWidth: 180
            Layout.alignment: Qt.AlignHCenter
            onClicked: root.retry()
        }
    }
}
