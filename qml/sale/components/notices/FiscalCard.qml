import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components

// De ce nu se poate vinde acum din cauza bonului fiscal (FiscalController.blockReason):
// un bon rămas neemis de la o vânzare anterioară, cota TVA nealeasă, serviciul fiscal oprit.
// Ca la biletul netipărit: casierul rezolvă de aici, apoi vinde. Fără bon rămas, atingerea
// cardului duce la Setări → Terminal fiscal (cota TVA, starea serviciului).
Rectangle {
    id: root

    readonly property bool opensSettings: !fiscal.hasPending

    signal settingsRequested()

    implicitHeight: column.implicitHeight + 24
    radius: 12
    color: Theme.warningSurface
    border.color: Theme.warningLine

    // Sub conținut, ca butonul „Verifică din nou” să-și primească singur atingerile.
    Components.TouchArea {
        anchors.fill: parent
        enabled: root.opensSettings
        onClicked: root.settingsRequested()
    }

    ColumnLayout {
        id: column

        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
            spacing: 8
            Layout.fillWidth: true

            Label {
                text: fiscal.blockReason
                color: Theme.warning
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Image {
                visible: root.opensSettings
                source: "qrc:/icons/chevron.png"
                sourceSize.width: 20
                sourceSize.height: 20
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
            }
        }

        // ultima eroare a bonului rămas, ca să știe ce să repare (hârtie, serviciu)
        Label {
            visible: fiscal.hasPending && fiscal.state === "failed" && fiscal.error !== ""
            text: fiscal.error
            color: Theme.danger
            font.pixelSize: 13 * Theme.fontScale
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Components.PrimaryButton {
            visible: fiscal.hasPending
            text: qsTr("Issue the fiscal receipt")
            busy: fiscal.busy
            Layout.fillWidth: true
            onClicked: fiscal.retry()
        }

        Components.PrimaryButton {
            visible: !fiscal.hasPending && fiscal.taxLetter !== "" && !fiscal.serviceAvailable
            text: qsTr("Check again")
            secondary: true
            Layout.fillWidth: true
            onClicked: fiscal.probe()
        }
    }
}
