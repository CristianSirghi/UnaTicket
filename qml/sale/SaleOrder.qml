import QtQuick 2.15

// Starea unei vânzări față de server: reducerile cursei, calculul sumei (fără să rămână ceva în
// bază), vânzarea cu o plată (deocamdată doar numerar), verificarea unei vânzări rămase fără
// răspuns și biletul netipărit. Pagina de vânzare îi dă parametrii (saleParams), iar pagina de
// încasare plata; amândouă doar arată ce e aici și nu știu nimic despre cereri.
QtObject {
    id: root

    // tipul plății din aplicație → pay_type de pe server
    readonly property var payTypes: ({ cash: 1 })

    property var discounts: []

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

    property int discountsReq: 0
    property int calcReq: 0
    property int saleReq: 0
    property int opReq: 0
    property int unprintedReq: 0

    signal saleDone(var result)
    signal reprintRequested(var ticket)
    // Locul sau cursa nu mai sunt valabile: pagina de dinainte se reîncarcă.
    signal reloadRequested(string what)
    // Serverul a schimbat suma: pagina recalculează.
    signal recalcNeeded()

    function loadDiscounts(codu) {
        root.discountsReq = gara.get("inlesniri", { codu: codu })
    }

    // Altă vânzare (s-au schimbat datele): id nou, ca serverul să n-o confunde cu cea refuzată.
    function forget() {
        root.opId = ""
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

    // Vânzarea cu o plată: { type: "cash", received }. Cardul va veni ca alt tip, cu datele
    // tranzacției de pe terminal; până atunci serverul îl refuză oricum (pay_type != 1).
    // params: ai paginii (saleParams); nu se schimbă, se trimite o copie.
    function sell(params, payment) {
        var payType = root.payTypes[payment.type]
        if (payType === undefined) {
            root.saleError = qsTr("This payment method is not available yet.")
            return
        }
        if (payment.received < root.total - 0.04) {
            root.saleError = qsTr("The amount received is less than the amount to pay.")
            return
        }
        if (root.opId === "")
            root.opId = gara.newOpId()
        var body = Object.assign({}, params)
        body.op_id = root.opId
        body.pay_type = payType
        body.suma = root.total.toFixed(1)
        body.primit = payment.received.toFixed(1)
        root.saleError = ""
        root.phase = "selling"
        root.saleReq = gara.post("vanzare", body)
    }

    function checkSale() {
        root.phase = "selling"
        root.saleError = ""
        root.opReq = gara.get("operatie", { op_id: root.opId })
    }

    function reprintUnprinted() {
        root.unprintedReq = gara.get("netiparit")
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
            root.reloadRequested(data.reincarca)
    }

    function handleSale(ok, data, message) {
        if (ok) {
            root.phase = "edit"
            root.saleDone(data)
        } else if (data && data.fara_raspuns) {
            root.phase = "unknown"
            root.saleError = message
        } else {
            root.phase = "edit"
            root.saleError = message
            if (data && data.netiparit)
                root.unprintedCode = data.netiparit
            if (data && data.reincarca)
                root.reloadRequested(data.reincarca)
            else if (data && data.suma_noua !== undefined)
                root.recalcNeeded()
        }
    }

    function handleOperation(ok, data, message) {
        if (!ok) {
            root.phase = "unknown"
            root.saleError = message
        } else if (data.stare === "gata") {
            root.phase = "edit"
            root.saleDone(data)
        } else if (data.stare === "inceput") {
            root.phase = "unknown"
            root.saleError = qsTr("The server is still processing the sale. Check again in a few seconds.")
        } else {
            // nu a ajuns în bază: se poate încerca din nou, cu alt id
            root.opId = ""
            root.phase = "edit"
            root.saleError = data.mesaj ? data.mesaj : qsTr("The sale was not recorded. You can try again.")
        }
    }

    property Connections replies: Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId === root.discountsReq) {
                if (ok)
                    root.discounts = data.inlesniri
            } else if (requestId === root.calcReq) {
                root.handleCalc(ok, data, message)
            } else if (requestId === root.saleReq) {
                root.handleSale(ok, data, message)
            } else if (requestId === root.opReq) {
                root.handleOperation(ok, data, message)
            } else if (requestId === root.unprintedReq) {
                if (ok && data.bilet)
                    root.reprintRequested(data.bilet)
                else if (ok)
                    root.unprintedCode = ""
                else
                    root.saleError = message
            }
        }
    }
}
