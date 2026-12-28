.pragma library

// Istoricul vânzărilor: lista serverului (comanda „istoric”) și jurnalul de pe aparat (saleLog)
// puse într-o singură listă, după op_id. Aici doar se hotărăște starea fiecăruia; textele sunt
// în pagini.
//
// kind:   ok | problem | failed
// reason: de ce (pagina îl face text):
//   ok:      "" | "returned" (toate biletele returnate sau anulate)
//   problem: "unprinted" (bilete netipărite) | "fiscal" (bonul n-a ieșit) | "no_receipt" (vânzarea
//            e pe server, dar bonul n-a fost nici măcar început) | "pending" (serverul
//            încă lucrează la ea) | "card_charged" (cardul e debitat, vânzarea nu există) |
//            "unknown" (fără legătură: nu se știe ce a ajuns la server)
//   failed:  "refused" (serverul a refuzat) | "card_declined" | "card_cancelled" (banii s-au
//            întors pe card) | "not_reached" (n-a ajuns la server; nu s-a încasat nimic)

function timeOf(ms) {
    var d = new Date(ms)
    function two(n) { return n < 10 ? "0" + n : String(n) }
    return two(d.getHours()) + ":" + two(d.getMinutes())
}

function activeTickets(item) {
    return (item.bilete || []).filter(function (b) { return b.activ })
}

function unprintedTickets(item) {
    return activeTickets(item).filter(function (b) { return b.tipariri === 0 })
}

// Suma vânzării fără biletele returnate. Se scad din total, că totalul e rotunjit la 10 bani.
function keptAmount(item) {
    var kept = Number(item.suma) || 0
    ;(item.bilete || []).forEach(function (b) {
        if (!b.activ)
            kept -= Number(b.suma) || 0
    })
    return Math.max(0, Math.round(kept * 100) / 100)
}

// cardul s-a debitat și banii n-au fost întorși
function cardCharged(local) {
    return local && (local.card === "aprobat" || local.card === "neanulat")
}

// Fără nicio urmă de bon în jurnalul aparatului: aplicația n-a apucat să-l înceapă (oprită
// între vânzare și bon). Doar pe terminalul fiscal și doar pentru vânzările de după ce jurnalul
// ține sigur fiecare bon (opts.since, secunde; fixat la prima pornire a versiunii).
function missingReceipt(item, opts) {
    return !!opts && opts.fiscalRequired && !item.fiscal && item.id > 0 && item.creat >= opts.since
}

function classifyServer(item, local, opts) {
    if (item.stare === "gata") {
        if ((item.bilete || []).length > 0 && activeTickets(item).length === 0)
            return { kind: "ok", reason: "returned" }
        // bonul început și oprit (aplicația căzută în timpul lui): FiscalController îl mai ține
        if (!item.fiscal && opts && item.id > 0 && item.id === opts.pendingSaleId)
            return { kind: "problem", reason: "fiscal" }
        if (missingReceipt(item, opts))
            return { kind: "problem", reason: "no_receipt" }
        if (unprintedTickets(item).length > 0)
            return { kind: "problem", reason: "unprinted" }
        if (item.fiscal && item.fiscal.tiparit === false)
            return { kind: "problem", reason: "fiscal" }
        return { kind: "ok", reason: "" }
    }
    if (item.stare === "inceput")
        return { kind: "problem", reason: "pending" }
    if (cardCharged(local))
        return { kind: "problem", reason: "card_charged" }
    if (local && local.card === "anulat")
        return { kind: "failed", reason: "card_cancelled" }
    return { kind: "failed", reason: "refused" }
}

// Doar pe aparat. serverKnown: lista serverului a venit, deci ce lipsește din ea n-a ajuns acolo.
// „gata” se scrie doar după confirmarea serverului: dacă lista lui n-o are, o ține în altă zi (ora
// aparatului și a serverului diferă la miezul nopții) sau la alt casier, deci aici nu se arată.
function classifyLocal(local, fiscal, serverKnown, opts) {
    if (local.card === "refuzat")
        return { kind: "failed", reason: "card_declined" }
    if (local.card === "anulat")
        return { kind: "failed", reason: "card_cancelled" }
    if (cardCharged(local))
        return { kind: "problem", reason: "card_charged" }
    if (local.stare === "esuat")
        return { kind: "failed", reason: "refused" }
    if (local.stare === "pregatit")
        return null     // pregătită, dar nici trimisă, nici plătită: nu s-a întâmplat nimic
    if (local.stare === "gata") {
        if (serverKnown)
            return null
        var pending = opts && local.id > 0 && local.id === opts.pendingSaleId
        return pending || fiscal.tiparit === false ? { kind: "problem", reason: "fiscal" }
                                                   : { kind: "ok", reason: "" }
    }
    return serverKnown ? { kind: "failed", reason: "not_reached" } : { kind: "problem", reason: "unknown" }
}

// serverRows: [] sau null (fără legătură); attempts: saleLog.attempts(zi);
// fiscalFor: function(saleId) → {document, tiparit, mesaj} sau {} (jurnalul aparatului);
// opts: {fiscalRequired, since, pendingSaleId} pentru „no_receipt” și „fiscal”
function merge(serverRows, attempts, fiscalFor, opts) {
    var byOp = {}
    attempts.forEach(function (a) { byOp[a.op_id] = a })
    var seen = {}
    var out = []

    ;(serverRows || []).forEach(function (r) {
        var local = byOp[r.op_id]
        seen[r.op_id] = true
        var item = Object.assign({}, r)
        item.creatMs = r.creat * 1000
        item.local = local || null
        item.fiscal = item.id > 0 ? fiscalFor(item.id) : {}
        if (item.fiscal && item.fiscal.document === undefined && item.fiscal.tiparit === undefined)
            item.fiscal = null
        if (!item.dest && local)
            item.dest = local.dest || ""
        if (!item.ora_cursa && local)
            item.ora_cursa = local.ora_cursa || ""
        var c = classifyServer(item, local, opts)
        item.kind = c.kind
        item.reason = c.reason
        out.push(item)
    })

    attempts.forEach(function (a) {
        if (seen[a.op_id])
            return
        var fiscal = a.id > 0 ? fiscalFor(a.id) : {}
        var c = classifyLocal(a, fiscal, serverRows !== null, opts)
        if (!c)
            return
        out.push({
            op_id: a.op_id, creatMs: a.creat, ora: timeOf(a.creat), stare: a.stare || "",
            mesaj: a.mesaj || "", id: a.id || 0, pay_type: a.pay_type || 0, suma: a.suma || 0,
            primit: 0, rrn: a.rrn || "", zi_cursa: a.zi_cursa || "", ora_cursa: a.ora_cursa || "",
            dest: a.dest || "", locuri: a.locuri || [], bilete: [], local: a,
            fiscal: fiscal && (fiscal.document !== undefined || fiscal.tiparit !== undefined) ? fiscal : null,
            onlyLocal: true, kind: c.kind, reason: c.reason
        })
    })

    out.sort(function (x, y) { return y.creatMs - x.creatMs })
    return out
}

function count(items, kind) {
    return kind === "all" ? items.length : items.filter(function (i) { return i.kind === kind }).length
}

// încasat în acea zi: doar vânzările înregistrate, fără biletele returnate
function collected(items) {
    var sum = 0
    items.forEach(function (i) {
        if (i.stare === "gata" && i.reason !== "returned")
            sum += keptAmount(i)
    })
    return sum
}

// Căutarea în ziua aleasă: destinația (fără diacritice), codul unui bilet, numărul bonului fiscal,
// un loc sau suma. fold: Gara.fold.
function matches(item, query, fold) {
    var q = fold(query).trim()
    if (q === "")
        return true
    if (fold(item.dest || "").indexOf(q) >= 0)
        return true
    // codul biletului: de la 3 cifre, ca un număr de loc să nu prindă orice cod
    if (q.length >= 3 && (item.bilete || []).some(function (b) { return String(b.cod).indexOf(q) >= 0 }))
        return true
    if (item.fiscal && item.fiscal.document && String(item.fiscal.document) === q)
        return true
    if ((item.locuri || []).some(function (l) { return String(l) === q }))
        return true
    return Number(item.suma || 0).toFixed(2).indexOf(q.replace(",", ".")) === 0
}
