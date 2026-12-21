import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components

// Bilet vândut de casier dar netipărit: baza nu lasă alte vânzări până nu se retipărește.
Rectangle {
    id: root

    property string code: ""

    signal reprintRequested()

    implicitHeight: column.implicitHeight + 24
    radius: 12
    color: Theme.warningSurface
    border.color: Theme.warningLine

    ColumnLayout {
        id: column

        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        Label {
            text: qsTr("Ticket %1 was sold but not printed. Reprint it before selling again.").arg(root.code)
            color: Theme.warning
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Components.PrimaryButton {
            text: qsTr("Reprint ticket")
            Layout.fillWidth: true
            onClicked: root.reprintRequested()
        }
    }
}
