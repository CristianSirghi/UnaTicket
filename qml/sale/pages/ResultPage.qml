import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components/tickets" as SaleUi
import "../Gara.js" as Gara

// După vânzare: întâi bonul fiscal (FiscalController, `fiscal`), apoi biletele, pe rând;
// serverul află ce bilete au ieșit pe hârtie (PRINTS) și ce nu (T0BILET_ERR).
// La retipărirea unui bilet rămas netipărit nu se emite bon: vânzarea îl are deja (ghid 6.6).
Page {
    id: root

    // {id, suma, primit, rest, bilete: [{cod, loc, suma, text}]}
    property var result: ({})
    property bool reprint: false
    // apare pe rândurile bonului fiscal
    property string destName: ""

    // ok, failed, skipped (aparatul nu e terminal fiscal); gol cât se emite
    property string fiscalResult: ""
    property string fiscalError: ""
    // biletele se tipăresc abia după primul răspuns pentru bon
    property bool waitingFiscal: false
    // id-ul vânzării poate veni din PHP ca text
    readonly property int saleId: Number(root.result.id) || 0
    readonly property bool byCard: Number(root.result.pay_type) === 2
    readonly property bool fiscalBusy: fiscal.busy && fiscal.pendingSaleId === root.saleId

    property var tickets: root.result.bilete || []
    property int printIndex: -1
    property var printed: []
    property var failed: []
    property string printStatus: ""
    property string serverError: ""
    property int confirmReq: 0
    property int errorReq: 0

    readonly property bool printing: root.printIndex >= 0 && root.printIndex < root.tickets.length
    readonly property bool hasPrinter: smartOnePrinter.terminal

    signal newSaleRequested()

    function startPrinting(list) {
        root.printed = []
        root.failed = []
        root.serverError = ""
        root.queue = list
        root.printIndex = -1
        root.printNext()
    }

    property var queue: []

    function printNext() {
        root.printIndex += 1
        if (root.printIndex >= root.queue.length) {
            root.printIndex = -1
            root.finishPrinting()
            return
        }
        var t = root.queue[root.printIndex]
        if (!t.text) {
            root.failed = root.failed.concat([t.cod])
            root.printStatus = qsTr("Ticket %1 has no text to print.").arg(t.cod)
            root.printNext()
            return
        }
        root.printStatus = qsTr("Printing ticket %1 of %2…").arg(root.printIndex + 1).arg(root.queue.length)
        smartOnePrinter.printDocument(Gara.ticketDocument(t.text), "bilet:" + t.cod)
    }

    function finishPrinting() {
        if (root.printed.length > 0)
            root.confirmReq = gara.post("vanzare_tiparit", { coduri: root.printed.join(",") })
        if (root.failed.length > 0)
            root.errorReq = gara.post("vanzare_eroare_tipar", { coduri: root.failed.join(",") })
        root.printStatus = root.failed.length === 0
            ? qsTr("Printed.")
            : qsTr("%1 ticket(s) did not print. Check the paper and reprint.").arg(root.failed.length)
    }

    function failedTickets() {
        var out = []
        for (var i = 0; i < root.tickets.length; ++i)
            if (root.failed.indexOf(root.tickets[i].cod) >= 0)
                out.push(root.tickets[i])
        return out
    }

    function printTickets() {
        if (root.hasPrinter)
            root.startPrinting(root.tickets)
        else
            root.printStatus = qsTr("No printer on this device: the ticket is only shown below.")
    }

    function retryFiscal() {
        root.fiscalResult = ""
        root.fiscalError = ""
        fiscal.retry()
    }

    Component.onCompleted: {
        if (root.reprint) {
            root.printTickets()
            return
        }
        root.waitingFiscal = true
        fiscal.issue(root.result, root.destName, gara.cashierName)
    }

    Connections {
        target: fiscal

        function onFinished(saleId, ok, message) {
            if (root.reprint || saleId !== root.saleId)
                return
            root.fiscalResult = !fiscal.required ? "skipped" : ok ? "ok" : "failed"
            root.fiscalError = message
            // Biletele ies și când bonul n-a mers: vânzarea există, iar bonul rămâne de
            // emis (pagina de vânzare nu lasă o vânzare nouă până atunci).
            if (root.waitingFiscal) {
                root.waitingFiscal = false
                root.printTickets()
            }
        }
    }

    Connections {
        target: smartOnePrinter

        function onPrintFinished(ok, reason, tag) {
            if (!root.printing || tag !== "bilet:" + root.queue[root.printIndex].cod)
                return
            var cod = root.queue[root.printIndex].cod
            if (ok)
                root.printed = root.printed.concat([cod])
            else {
                root.failed = root.failed.concat([cod])
                root.printStatus = reason
            }
            root.printNext()
        }
    }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.confirmReq && requestId !== root.errorReq)
                return
            if (!ok)
                root.serverError = message
        }
    }

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: root.reprint ? qsTr("Reprint") : qsTr("Sale complete")
        onBackRequested: {
            if (!root.printing && !root.fiscalBusy && !root.waitingFiscal)
                root.newSaleRequested()
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 24 + safeArea.bottom
        clip: true

        ColumnLayout {
            id: col

            x: 16
            width: parent.width - 32
            spacing: 10

            // Restul: primul lucru pe care îl caută casierul (la card, suma luată de pe card).
            Rectangle {
                visible: !root.reprint
                Layout.fillWidth: true
                implicitHeight: 96
                radius: 14
                color: Theme.surface
                border.color: Theme.border

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.byCard ? qsTr("Paid by card") : qsTr("Change")
                        color: Theme.textSecondary
                    }

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Gara.money(root.byCard ? root.result.suma : root.result.rest)
                        font.pixelSize: 34 * Theme.fontScale
                        font.bold: true
                        color: Theme.success
                    }
                }
            }

            Label {
                visible: !root.reprint && !root.byCard
                text: qsTr("Paid %1, received %2").arg(Gara.money(root.result.suma)).arg(Gara.money(root.result.primit))
                color: Theme.textSecondary
                Layout.alignment: Qt.AlignHCenter
            }

            // Bonul fiscal: se emite, s-a tipărit, sau a rămas de emis.
            RowLayout {
                visible: !root.reprint
                Layout.fillWidth: true
                spacing: 8

                BusyIndicator {
                    visible: root.fiscalBusy
                    running: root.fiscalBusy
                    implicitWidth: 28
                    implicitHeight: 28
                }

                Label {
                    text: root.fiscalBusy
                          ? (fiscal.state === "printing" ? qsTr("Printing the fiscal receipt…")
                                                         : qsTr("Issuing the fiscal receipt…"))
                          : root.fiscalResult === "ok" ? qsTr("Fiscal receipt printed.")
                          : root.fiscalResult === "failed" ? qsTr("The fiscal receipt was not issued: %1").arg(root.fiscalError)
                          : root.fiscalResult === "skipped" ? qsTr("No fiscal receipt: this device is not a fiscal terminal.")
                          : ""
                    visible: text !== ""
                    color: root.fiscalResult === "failed" ? Theme.danger
                         : root.fiscalResult === "skipped" ? Theme.warning
                         : Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Components.PrimaryButton {
                visible: root.fiscalResult === "failed" && !root.fiscalBusy && !root.printing
                         && fiscal.hasPending && fiscal.pendingSaleId === root.saleId
                text: qsTr("Issue the fiscal receipt again")
                Layout.fillWidth: true
                onClicked: root.retryFiscal()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                BusyIndicator {
                    visible: root.printing
                    running: root.printing
                    implicitWidth: 28
                    implicitHeight: 28
                }

                Label {
                    text: root.printStatus
                    color: root.failed.length > 0 ? Theme.danger : Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Label {
                visible: root.serverError !== ""
                text: qsTr("The server did not record the printing: %1").arg(root.serverError)
                color: Theme.warning
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Components.PrimaryButton {
                visible: root.hasPrinter && !root.printing && root.failed.length > 0
                text: qsTr("Reprint failed tickets")
                Layout.fillWidth: true
                onClicked: root.startPrinting(root.failedTickets())
            }

            Components.PrimaryButton {
                text: root.reprint ? qsTr("Back to sale") : qsTr("New sale")
                enabled: !root.printing && !root.fiscalBusy && !root.waitingFiscal
                secondary: root.failed.length > 0 || root.fiscalResult === "failed"
                Layout.fillWidth: true
                onClicked: root.newSaleRequested()
            }

            // Textul biletelor, cum iese pe hârtie.
            Repeater {
                model: root.tickets

                delegate: SaleUi.TicketPreview {
                    ticketText: modelData.text
                    availableWidth: col.width
                    Layout.fillWidth: true
                }
            }
        }
    }
}
