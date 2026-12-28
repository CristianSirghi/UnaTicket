import QtQuick 2.15

// Starea unei vânzări față de server: reducerile cursei, calculul sumei (fără să rămână ceva în
// bază), vânzarea cu o plată (numerar sau card), verificarea unei vânzări rămase fără răspuns
// și biletul netipărit. Pagina de vânzare îi dă parametrii (saleParams), iar paginile de
// încasare plata; toate doar arată ce e aici și nu știu nimic despre cereri.
QtObject {
    id: root

    // tipul plății din aplicație → pay_type de pe server
    readonly property var payTypes: ({ cash: 1, card: 2 })

    property var discounts: []
    // de ce n-au venit reducerile; fără el lista goală ar părea „cursa n-are reduceri”
    property string discountsError: ""
    property string discountsTrip: ""

    property real total: 0
    property var details: ({})
    // suma fiecărui loc, din calcul: { loc: suma }
    property var seatSums: ({})
    property bool calcReady: false
    property bool calcBusy: false
    property string calcError: ""

    // edit | selling | unknown (vânzarea trimisă fără răspuns)
    property string phase: "edit"
    property string saleError: ""
    property string opId: ""
    property string unprintedCode: ""
    // pentru jurnalul local (saleLog): unde merge și ora cursei
    property string destName: ""
    property string tripTime: ""

    property int discountsReq: 0
    property int calcReq: 0
    property int saleReq: 0
    property int opReq: 0
    property int unprintedReq: 0
    property int unprintedCheckReq: 0
    property int pingReq: 0

    // Înainte de plata cu cardul: serverul răspunde? (reach)
    property bool reaching: false
    property var onReached: null

    // Pagina de card ține reîncărcarea locurilor/curselor până anulează plata: reîncărcarea ar
    // închide pagina în mijlocul anulării. O dă mai departe la ieșire (releaseReload).
    property bool holdReload: false
    property string heldReload: ""
    property string heldMessage: ""

    signal saleDone(var result)
    // Serverul a spus sigur că vânzarea nu s-a înregistrat (refuz, sau „nu există” la verificare).
    // checked: răspunsul e de la verificare („operatie”), nu de la cererea de vânzare.
    // La card banii sunt deja luați: pagina de card retrimite vânzarea sau anulează plata.
    signal saleRefused(string message, bool checked)
    signal reprintRequested(var ticket)
    // Locul sau cursa nu mai sunt valabile: pagina de dinainte se reîncarcă și spune de ce.
    signal reloadRequested(string what, string message)
    // Serverul a schimbat suma: pagina recalculează.
    signal recalcNeeded()

    function loadDiscounts(codu) {
        root.discountsTrip = codu
        root.discountsError = ""
        root.discountsReq = gara.get("inlesniri", { codu: codu })
    }

    // Altă vânzare (s-au schimbat datele): id nou, ca serverul să n-o confunde cu cea refuzată.
    function forget() {
        root.opId = ""
    }

    // O plată cu cardul nouă: pay_id-ul de pe terminal e chiar op_id-ul vânzării, deci fiecare
    // încercare (după un card refuzat sau o plată anulată) are id nou.
    function newOperation() {
        root.opId = gara.newOpId()
        return root.opId
    }

    // Vânzarea plătită pe terminal, după o repornire: se continuă cu id-ul plății.
    function resume(opId) {
        root.opId = opId
    }

    // missing: ce lipsește încă pe locuri; baza ar refuza oricum, deci nu se trimite nimic.
    function calculate(params, missing) {
        if (missing !== "") {
            root.calcReady = false
            root.calcError = missing
            return
        }
        root.calcReady = false
        root.calcBusy = true
        root.calcError = ""
        root.calcReq = gara.post("vanzare_calcul", params)
    }

    // Cererea „vanzare” cu o plată: { type: "cash", received } sau { type: "card", received }
    // (la card received = suma de luat de pe card). null, cu saleError, dacă nu se poate vinde.
    // params: ai paginii (saleParams); nu se schimbă, cererea are o copie.
    function saleBody(params, payment) {
        var payType = root.payTypes[payment.type]
        if (payType === undefined) {
            root.saleError = qsTr("This payment method is not available yet.")
            return null
        }
        if (payment.received < root.total - 0.04) {
            root.saleError = qsTr("The amount received is less than the amount to pay.")
            return null
        }
        if (root.opId === "")
            root.opId = gara.newOpId()
        var body = Object.assign({}, params)
        body.op_id = root.opId
        body.pay_type = payType
        body.suma = root.total.toFixed(1)
        body.primit = payment.received.toFixed(1)
        saleLog.note(root.opId, {
            stare: "pregatit", pay_type: payType, suma: root.total, dest: root.destName,
            ora_cursa: root.tripTime, zi_cursa: params.zi || "",
            locuri: String(params.locuri || "").split(",").filter(function (l) { return l !== "" })
        })
        return body
    }

    function sell(params, payment) {
        var body = root.saleBody(params, payment)
        if (body)
            root.send(body)
    }

    // Trimite o cerere gata făcută. La card: cea salvată la începutul plății, cu rrn/auth, poate
    // după o repornire; același op_id, deci serverul n-o vinde de două ori.
    function send(body) {
        root.opId = body.op_id
        root.saleError = ""
        root.phase = "selling"
        saleLog.note(root.opId, { stare: "trimis" })
        root.saleReq = gara.post("vanzare", body)
    }

    function requestReload(what, message) {
        if (root.holdReload) {
            root.heldReload = what
            root.heldMessage = message
        } else {
            root.reloadRequested(what, message)
        }
    }

    // false dacă nu era nimic de reîncărcat (pagina de card se închide singură).
    function releaseReload() {
        var what = root.heldReload
        root.holdReload = false
        root.heldReload = ""
        if (what === "")
            return false
        root.reloadRequested(what, root.heldMessage)
        return true
    }

    // Vânzarea există în bază. La card, plata de pe terminal e acum legată de ea.
    function done(data) {
        saleLog.note(root.opId, { stare: "gata", id: Number(data.id) || 0, mesaj: "" })
        root.phase = "edit"
        if (card.state === "approved" && card.payId === root.opId) {
            data.label = card.label
            card.finish()
        }
        root.saleDone(data)
    }

    // Plata cu cardul pornește doar dacă serverul răspunde: altfel banii s-ar lua, iar vânzarea
    // n-ar avea cum să ajungă în bază. onReady se cheamă doar la răspuns; altfel saleError.
    function reach(onReady) {
        root.saleError = ""
        root.reaching = true
        root.onReached = onReady
        root.pingReq = gara.ping()
    }

    function handlePing(ok, message) {
        var onReady = root.onReached
        root.reaching = false
        root.onReached = null
        if (!ok)
            root.saleError = qsTr("The card payment did not start: %1").arg(message)
        else if (onReady)
            onReady()
    }

    function checkSale() {
        root.phase = "selling"
        root.saleError = ""
        root.opReq = gara.get("operatie", { op_id: root.opId })
    }

    function reprintUnprinted() {
        root.unprintedReq = gara.get("netiparit")
    }

    // La întoarcerea pe pagină: biletul rămas poate a ieșit între timp.
    function checkUnprinted() {
        if (root.unprintedCode !== "")
            root.unprintedCheckReq = gara.get("netiparit")
    }

    function handleCalc(ok, data, message) {
        root.calcBusy = false
        if (ok) {
            var sums = {}
            var list = data.bilete || []
            for (var i = 0; i < list.length; ++i)
                sums[list[i].loc] = list[i].suma
            root.seatSums = sums
            root.total = data.suma
            root.details = data.detalii
            root.calcReady = true
            return
        }
        root.calcReady = false
        root.calcError = message
        if (data && data.netiparit)
            root.unprintedCode = data.netiparit
        if (data && data.reincarca)
            root.requestReload(data.reincarca, message)
    }

    function handleSale(ok, data, message) {
        if (ok && Number(data.id) > 0) {
            root.done(data)
        } else if (ok) {
            // aceeași vânzare trimisă a doua oară: serverul spune doar în ce stare e
            root.handleOperation(ok, data, message)
        } else if (data && (data.fara_raspuns || data.stare === "inceput")) {
            // fără răspuns, sau aceeași vânzare e încă în lucru pe server: nu e un refuz
            root.phase = "unknown"
            root.saleError = message
            saleLog.note(root.opId, { stare: "necunoscut", mesaj: message })
        } else {
            saleLog.note(root.opId, { stare: "esuat", mesaj: message })
            root.phase = "edit"
            root.saleError = message
            root.saleRefused(message, false)
            if (data && data.netiparit)
                root.unprintedCode = data.netiparit
            if (data && data.reincarca)
                root.requestReload(data.reincarca, message)
            else if (data && data.suma_noua !== undefined)
                root.recalcNeeded()
        }
    }

    function handleOperation(ok, data, message) {
        if (!ok) {
            root.phase = "unknown"
            root.saleError = message
        } else if (data.stare === "gata") {
            root.done(data)
        } else if (data.stare === "inceput") {
            root.phase = "unknown"
            root.saleError = qsTr("The server is still processing the sale. Check again in a few seconds.")
        } else {
            // nu a ajuns în bază: se poate încerca din nou. Id-ul rămâne: dacă prima cerere ajunge
            // totuși mai târziu, serverul nu vinde de două ori
            saleLog.note(root.opId, { stare: "esuat", mesaj: data.mesaj || "" })
            root.phase = "edit"
            root.saleError = data.mesaj ? data.mesaj : qsTr("The sale was not recorded. You can try again.")
            root.saleRefused(root.saleError, true)
        }
    }

    property Connections replies: Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId === root.discountsReq) {
                if (ok)
                    root.discounts = data.inlesniri
                else
                    root.discountsError = message
            } else if (requestId === root.calcReq) {
                root.handleCalc(ok, data, message)
            } else if (requestId === root.saleReq) {
                root.handleSale(ok, data, message)
            } else if (requestId === root.opReq) {
                root.handleOperation(ok, data, message)
            } else if (requestId === root.pingReq) {
                root.handlePing(ok, message)
            } else if (requestId === root.unprintedReq) {
                if (ok && data.bilet)
                    root.reprintRequested(data.bilet)
                else if (ok)
                    root.unprintedCode = ""
                else
                    root.saleError = message
            } else if (requestId === root.unprintedCheckReq) {
                if (ok && !data.bilet) {
                    root.unprintedCode = ""
                    // suma nu s-a putut calcula cât biletul era netipărit
                    root.recalcNeeded()
                }
            }
        }
    }
}
