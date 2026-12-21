import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components

// După vânzare, ceva n-a ieșit pe hârtie: un singur loc care spune ce a rămas și un singur buton
// care reia totul în ordine (bonul fiscal, apoi biletele). printing: SalePrinting-ul paginii.
Rectangle {
    id: root

    property var printing: null

    readonly property bool paperOut: root.printing !== null && root.printing.paperOut
    readonly property int ticketsLeft: root.printing ? root.printing.failed.length : 0
    readonly property bool fiscalLeft: root.printing !== null && root.printing.fiscalLeft

    // De ce s-a oprit: lipsa hârtiei spune tot; altfel motivul de la imprimantă sau de la bon.
    readonly property string reason: {
        if (!root.printing || root.paperOut)
            return ""
        if (root.printing.printError !== "")
            return root.printing.printError
        return root.printing.fiscalError
    }

    function leftText() {
        var parts = []
        if (root.fiscalLeft)
            parts.push(qsTr("the fiscal receipt"))
        if (root.ticketsLeft > 0)
            parts.push(qsTr("%n ticket(s)", "", root.ticketsLeft))
        return qsTr("Left to print: %1").arg(parts.join(qsTr(" and ")))
    }

    signal resumeRequested()

    implicitHeight: column.implicitHeight + 24
    radius: 12
    color: Theme.warningSurface
    border.color: Theme.warningLine

    ColumnLayout {
        id: column

        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        Label {
            text: root.paperOut ? qsTr("The paper ran out") : qsTr("Not everything printed")
            font.bold: true
            color: Theme.warning
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Label {
            text: root.paperOut
                  ? qsTr("The sale is done. Put in a new roll, then continue.")
                  : qsTr("The sale is done. %1").arg(root.reason)
            color: Theme.textPrimary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Label {
            text: root.leftText()
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Components.PrimaryButton {
            text: root.paperOut ? qsTr("Paper is in, print") : qsTr("Print again")
            Layout.fillWidth: true
            Layout.topMargin: 6
            onClicked: root.resumeRequested()
        }
    }
}
