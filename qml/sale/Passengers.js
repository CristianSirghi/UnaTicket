.pragma library

// Regulile pentru locurile unei vânzări: ce date lipsesc, cum se grupează rândurile, ce scrie pe
// ele. Un pasager e { loc, inlesnire, certificat, nume, pasaport }; reducerile vin de la server.

function empty(loc) {
    return { loc: loc, inlesnire: "", certificat: "", nume: "", pasaport: "" }
}

function hasData(p) {
    return p.inlesnire !== "" || p.certificat !== "" || p.nume !== "" || p.pasaport !== ""
}

function discountFor(discounts, code) {
    for (var i = 0; i < discounts.length; ++i)
        if (discounts[i].cod === code)
            return discounts[i]
    return null
}

function discountName(d) {
    return d.denumire.charAt(0).toUpperCase() + d.denumire.slice(1)
}

// Felul vagonului din câmpul de pașaport (reducerea M): baza primește doar „C” sau „N” latin,
// mare; tastatura poate da „c” sau „С” rusesc, care arată la fel.
function passportType(text) {
    var t = text.trim().toUpperCase()
    return t === "\u0421" ? "C" : t
}

// Ce lipsește pe un loc; "" = nimic. Aceleași reguli ca triggerul bazei. Lungimea legitimației
// (8–13) n-o verificăm: pe producție regula e comentată în trigger și o treime din legitimațiile
// reale ies din interval; pe test o refuză baza, la calcul.
function problem(p, discounts, tripPassport) {
    var d = discountFor(discounts, p.inlesnire)
    if (d && d.cere_legitimatie && p.certificat.trim() === "")
        return qsTr("Enter the discount document number.")
    if ((d && d.cere_nume || tripPassport) && p.nume.trim() === "")
        return qsTr("Enter the passenger's name.")
    if (d && d.pasaport_tip && ["C", "N"].indexOf(p.pasaport) < 0)
        return qsTr("Enter C (upholstered) or N (not upholstered) in the passport field.")
    if ((tripPassport || (d && d.cere_pasaport === true)) && p.pasaport.trim() === "")
        return qsTr("Enter the passport number.")
    return ""
}

// Primul loc cu date lipsă, ca text: „Locul 8: introduceți…”; "" = toate sunt complete.
function missing(passengers, discounts, tripPassport) {
    for (var i = 0; i < passengers.length; ++i) {
        var m = problem(passengers[i], discounts, tripPassport)
        if (m !== "")
            return qsTr("Seat %1: %2").arg(passengers[i].loc)
                   .arg(m.charAt(0).toLowerCase() + m.slice(1))
    }
    return ""
}

// Rândurile listei: până la 3 locuri (sau grupul deschis) fiecare separat; altfel locurile cu
// date separat și restul strânse într-un rând. [{ group: false, index } | { group: true, locs }]
function rows(passengers, expanded, tripPassport) {
    var single = passengers.length <= 3 || expanded || tripPassport
    var out = []
    var plain = []
    for (var i = 0; i < passengers.length; ++i) {
        if (single || hasData(passengers[i]))
            out.push({ group: false, index: i })
        else
            plain.push(i)
    }
    if (plain.length === 1)
        out.push({ group: false, index: plain[0] })
    else if (plain.length > 1)
        out.push({ group: true, locs: plain.map(function (k) { return passengers[k].loc }) })
    return out
}

// Textul și culoarea rândului unui loc. tone: 0 gri, 1 cu reducere, 2 lipsesc date.
function detail(p, discounts, tripPassport) {
    var d = discountFor(discounts, p.inlesnire)
    var bad = problem(p, discounts, tripPassport) !== ""
    if (d) {
        var name = discountName(d)
        if (bad)
            // „·” stă în afara textului tradus: lupdate citește .js-urile în altă codificare
            return { tone: 2, text: name + " · " + qsTr("data missing") }
        return { tone: 1, text: p.nume !== "" ? name + " · " + p.nume : name }
    }
    if (bad)
        return { tone: 2, text: qsTr("Enter name and passport") }
    if (p.nume !== "")
        return { tone: 0, text: p.nume }
    return { tone: 0, text: qsTr("no discount") }
}

// Suma unor locuri, din calcul; "" cât timp nu e calculată.
function price(seatSums, locs) {
    var sum = 0
    for (var i = 0; i < locs.length; ++i) {
        if (seatSums[locs[i]] === undefined)
            return ""
        sum += Number(seatSums[locs[i]])
    }
    return sum.toFixed(2)
}

// Componentele sumei pe un rând: „tarif 122.00 · comision vânzare în avans 9.00”
function detailsText(details) {
    var names = {
        tarif: qsTr("fare"),
        comision: qsTr("advance sale fee"),
        bagaj: qsTr("luggage"),
        reducere: qsTr("discount"),
        rezervare_loc: qsTr("seat reservation"),
        bronare: qsTr("booking")
    }
    var order = ["tarif", "bagaj", "rezervare_loc", "bronare", "comision", "reducere"]
    return Object.keys(details).filter(function (k) {
        return Number(details[k]) !== 0
    }).sort(function (a, b) {
        var ia = order.indexOf(a), ib = order.indexOf(b)
        return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib)
    }).map(function (k) {
        return (names[k] || k) + " " + Number(details[k]).toFixed(2)
    }).join(" · ")
}
