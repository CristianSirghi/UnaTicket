import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components
import "../../Gara.js" as Gara
import "../../Passengers.js" as Passengers

// „De plată” cu suma de la server și, dedesubt, din ce se compune (tarif, comision...).
// Cât se calculează: rotița; la eroare: mesajul și, dacă are sens, „Calculează din nou”.
ColumnLayout {
    id: root

    property real total: 0
    property var details: ({})
    property bool ready: false
    property bool busy: false
    property string error: ""
    property bool canRetry: false

    signal retryRequested()

    spacing: 2

    RowLayout {
        Layout.fillWidth: true

        Label {
            text: qsTr("To pay")
            font.pixelSize: 16 * Theme.fontScale
            color: Theme.textPrimary
            Layout.fillWidth: true
        }

        BusyIndicator {
            visible: root.busy
            running: root.busy
            implicitWidth: 30
            implicitHeight: 30
        }

        Label {
            visible: !root.busy
            text: root.ready ? Gara.money(root.total) : "—"
            font.pixelSize: 26 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
        }
    }

    Label {
        visible: root.ready && text !== ""
        text: Passengers.detailsText(root.details)
        font.pixelSize: 12 * Theme.fontScale
        color: Theme.textSecondary
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignRight
        Layout.fillWidth: true
    }

    Label {
        visible: root.error !== ""
        text: root.error
        color: Theme.danger
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
        Layout.topMargin: 6
    }

    Components.PrimaryButton {
        visible: root.error !== "" && !root.busy && root.canRetry
        text: qsTr("Calculate again")
        secondary: true
        Layout.fillWidth: true
        Layout.topMargin: 6
        onClicked: root.retryRequested()
    }
}
