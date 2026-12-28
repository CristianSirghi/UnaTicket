import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../../sale/Gara.js" as Gara
import "../History.js" as History

// Butoanele bonului fiscal din detaliul unei vânzări, doar pe aparatul care a făcut vânzarea:
// - bonul rămas neterminat (FiscalController îl mai ține): se tipărește;
// - vânzarea fără niciun bon („no_receipt”: salvată pe server, dar aplicația n-a apucat să
//   emită bonul): se emite acum, după o confirmare, cu biletele nereturnate și suma lor;
// - bonul deja ieșit: se retipărește identic (/print_check, vezi FiscalReprint).
ColumnLayout {
    id: root

    property var item: null
    // un bilet se tipărește chiar acum: imprimanta e ocupată
    property bool ticketBusy: false

    readonly property bool fiscalLeft: root.item !== null && root.item.id > 0 && fiscal.hasPending
                                       && fiscal.pendingSaleId === root.item.id
    readonly property bool canIssue: root.item !== null && root.item.reason === "no_receipt"
                                     && fiscal.required && !fiscal.hasPending
    readonly property bool canReprint: root.item !== null && !root.fiscalLeft && !!root.item.fiscal
                                       && !!root.item.fiscal.document && root.item.fiscal.tiparit === true
    property string message: ""
    property bool failed: false

    function issue() {
        var i = root.item
        var kept = History.keptAmount(i)
        // o parte din bilete returnate: bonul e doar pentru cele rămase, fără rest
        var received = kept === i.suma ? i.primit : kept
        root.message = ""
        fiscal.issue({
            id: i.id, pay_type: i.pay_type, suma: kept, primit: received,
            rest: Math.max(0, received - kept), bilete: History.activeTickets(i)
        }, Gara.placeName(i.dest || ""), gara.cashierName)
    }

    spacing: 12

    Connections {
        target: fiscalReprint

        function onFinished(documentNumber, ok, message) {
            root.failed = !ok
            root.message = ok ? qsTr("Fiscal receipt %1 printed again.").arg(documentNumber)
                              : qsTr("The fiscal receipt did not print: %1").arg(message)
        }
    }

    Connections {
        target: fiscal

        function onFinished(saleId, ok, message) {
            if (!root.item || saleId !== root.item.id)
                return
            root.failed = !ok
            root.message = ok ? qsTr("Fiscal receipt issued.")
                              : qsTr("The fiscal receipt did not print: %1").arg(message)
        }
    }

    Components.PrimaryButton {
        visible: root.fiscalLeft
        text: qsTr("Print the fiscal receipt")
        busy: fiscal.busy
        Layout.fillWidth: true
        onClicked: fiscal.retry()
    }

    Components.PrimaryButton {
        visible: root.canIssue
        enabled: !fiscal.busy && !root.ticketBusy
        text: qsTr("Issue the fiscal receipt")
        busy: fiscal.busy
        Layout.fillWidth: true
        onClicked: confirm.open()
    }

    Button {
        id: copyButton

        visible: root.canReprint
        enabled: !fiscalReprint.busy && !fiscal.busy && !root.ticketBusy
        text: fiscalReprint.busy ? qsTr("Printing…") : qsTr("Reprint the fiscal receipt")
        font.pixelSize: 14 * Theme.fontScale
        Layout.fillWidth: true
        onClicked: {
            root.message = ""
            fiscalReprint.reprint(root.item.fiscal.document)
        }

        background: Rectangle {
            implicitHeight: 44
            radius: 12
            color: "transparent"
            border.color: Theme.border
            opacity: copyButton.enabled ? (copyButton.pressed ? 0.7 : 1) : 0.45
        }

        contentItem: Label {
            text: copyButton.text
            font: copyButton.font
            color: Theme.primary
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    Label {
        visible: root.message !== ""
        text: root.message
        color: root.failed ? Theme.danger : Theme.textSecondary
        font.pixelSize: 13 * Theme.fontScale
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }

    Components.ConfirmDialog {
        id: confirm

        title: qsTr("Issue the fiscal receipt?")
        text: qsTr("Issue it only if the customer did not get a receipt for this sale. "
                   + "If unsure, check the document list in the SmartOne app first.")
        acceptText: qsTr("Issue")
        onAccepted: root.issue()
    }
}
