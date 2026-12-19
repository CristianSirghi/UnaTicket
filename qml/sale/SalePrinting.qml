import QtQuick 2.15
import "Gara.js" as Gara

// Ce iese pe hârtie după vânzare: întâi bonul fiscal (FiscalController, `fiscal`), apoi biletele,
// pe rând; serverul află ce bilete au ieșit (vanzare_tiparit) și ce nu (vanzare_eroare_tipar).
// La primul bilet care nu iese se oprește: dacă s-a terminat hârtia, nici restul n-ar ieși.
// resume() reia de unde a rămas, în ordine: bonul (retipărit dacă e deja emis), apoi biletele.
// La retipărirea unui bilet rămas netipărit nu se emite bon: vânzarea îl are deja (ghid 6.6).
// Biletele ies și când bonul n-a mers din alt motiv: vânzarea există, iar bonul rămâne de dus la
// capăt (pagina de vânzare nu lasă o vânzare nouă până atunci).
QtObject {
    id: root

    // {id, suma, primit, rest, bilete: [{cod, loc, suma, text}]}
    property var result: ({})
    property bool reprint: false
    // apare pe rândurile bonului fiscal
    property string destName: ""

    // id-ul vânzării poate veni din PHP ca text
    readonly property int saleId: Number(root.result.id) || 0
    readonly property var tickets: root.result.bilete || []
    readonly property bool hasPrinter: smartOnePrinter.terminal

    // ok, failed, skipped (aparatul nu e terminal fiscal); gol cât se emite
    property string fiscalResult: ""
    property string fiscalError: ""
    // biletele se tipăresc abia după răspunsul pentru bon
    property bool waitingFiscal: false
    readonly property bool fiscalBusy: fiscal.busy && fiscal.pendingSaleId === root.saleId
    // bonul vânzării a rămas de dus la capăt (neemis, sau emis și netipărit)
    readonly property bool fiscalLeft: root.fiscalResult === "failed" && fiscal.hasPending
                                       && fiscal.pendingSaleId === root.saleId

    property var queue: []
    property int printIndex: -1
    // biletele ieșite la ultima trecere, și cele rămase (nereușite sau neîncercate)
    property var printed: []
    property var failed: []
    property string printStatus: ""
    property string printError: ""
    property string serverError: ""
    property int confirmReq: 0
    property int errorReq: 0
    // după o tipărire nereușită imprimanta a spus că nu are hârtie
    property bool paperOut: false
    // biletele au trecut o dată prin imprimantă: de acum se tipăresc doar cele rămase
    property bool ticketsStarted: false

    readonly property bool printing: root.printIndex >= 0 && root.printIndex < root.queue.length
    readonly property bool busy: root.printing || root.fiscalBusy || root.waitingFiscal
    // ceva n-a ieșit pe hârtie și se reia din panou (resume)
    readonly property bool stuck: !root.busy && (root.fiscalLeft || root.failed.length > 0)

    function start() {
        if (root.reprint) {
            root.printTickets(root.tickets)
            return
        }
        root.waitingFiscal = true
        fiscal.issue(root.result, root.destName, gara.cashierName)
    }

    function resume() {
        root.paperOut = false
        if (root.fiscalLeft) {
            root.fiscalResult = ""
            root.fiscalError = ""
            root.waitingFiscal = true
            fiscal.retry()
            return
        }
        root.printTickets(root.failedTickets())
    }

    function failedTickets() {
        return root.tickets.filter(function (t) { return root.failed.indexOf(t.cod) >= 0 })
    }

    function printTickets(list) {
        root.ticketsStarted = true
        root.printed = []
        root.failed = []
        root.printError = ""
        root.serverError = ""
        if (!root.hasPrinter) {
            root.printStatus = qsTr("No printer on this device: the ticket is only shown below.")
            return
        }
        root.queue = list
        root.printIndex = -1
        root.printNext()
    }

    function printNext() {
        root.printIndex += 1
        if (root.printIndex >= root.queue.length) {
            root.finishPrinting()
            return
        }
        var t = root.queue[root.printIndex]
        if (!t.text) {
            root.stopAt(qsTr("Ticket %1 has no text to print.").arg(t.cod))
            return
        }
        root.printStatus = qsTr("Printing ticket %1 of %2…").arg(root.printIndex + 1).arg(root.queue.length)
        smartOnePrinter.printDocument(Gara.ticketDocument(t.text), "bilet:" + t.cod)
    }

    // Biletul curent n-a ieșit: el și cele de după rămân de tipărit.
    function stopAt(reason) {
        root.failed = root.queue.slice(root.printIndex).map(function (t) { return t.cod })
        root.printError = reason
        root.paperOut = smartOnePrinter.available && !smartOnePrinter.hasPaper()
        root.finishPrinting()
    }

    function finishPrinting() {
        root.printIndex = -1
        root.queue = []
        if (root.printed.length > 0)
            root.confirmReq = gara.post("vanzare_tiparit", { coduri: root.printed.join(",") })
        if (root.failed.length > 0)
            root.errorReq = gara.post("vanzare_eroare_tipar", { coduri: root.failed.join(",") })
        root.printStatus = root.failed.length === 0 ? qsTr("Printed.") : ""
    }

    property Connections fiscalReplies: Connections {
        target: fiscal

        function onFinished(saleId, ok, message) {
            if (root.reprint || saleId !== root.saleId || !root.waitingFiscal)
                return
            root.waitingFiscal = false
            root.fiscalResult = !fiscal.required ? "skipped" : ok ? "ok" : "failed"
            root.fiscalError = message
            // la reluare biletele ieșite deja nu se mai tipăresc
            var left = root.ticketsStarted ? root.failedTickets() : root.tickets
            if (left.length > 0)
                root.printTickets(left)
            else if (root.fiscalResult === "failed")
                root.paperOut = smartOnePrinter.available && !smartOnePrinter.hasPaper()
        }
    }

    property Connections printerReplies: Connections {
        target: smartOnePrinter

        function onPrintFinished(ok, reason, tag) {
            if (!root.printing || tag !== "bilet:" + root.queue[root.printIndex].cod)
                return
            if (!ok) {
                root.stopAt(reason)
                return
            }
            root.printed = root.printed.concat([root.queue[root.printIndex].cod])
            root.printNext()
        }
    }

    property Connections serverReplies: Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if ((requestId === root.confirmReq || requestId === root.errorReq) && !ok)
                root.serverError = message
        }
    }
}
