.pragma library
.import "History.js" as History

// Textele istoricului pentru o vânzare unită de History.merge.

function kindText(kind) {
    if (kind === "ok")
        return qsTr("done")
    if (kind === "problem")
        return qsTr("incomplete")
    return qsTr("failed")
}

function payText(payType) {
    if (payType === 1)
        return qsTr("cash")
    if (payType === 2)
        return qsTr("card")
    return ""
}

// Rândul de sub destinație: plata și ce s-a întâmplat.
function summary(item) {
    var pay = payText(item.pay_type)
    var what = ""
    switch (item.reason) {
    case "returned": what = qsTr("tickets returned"); break
    case "unprinted": what = qsTr("%n ticket(s) not printed", "", History.unprintedTickets(item).length); break
    case "fiscal": what = qsTr("receipt not printed"); break
    case "no_receipt": what = qsTr("no fiscal receipt"); break
    case "pending": what = qsTr("still being processed"); break
    case "card_charged": what = qsTr("card charged, sale not recorded"); break
    case "unknown": what = qsTr("not known if it reached the server"); break
    case "refused": what = qsTr("not recorded"); break
    case "card_declined": what = qsTr("payment failed, nothing charged"); break
    case "card_cancelled": what = qsTr("cancelled, money returned"); break
    case "not_reached": what = qsTr("did not reach the server, nothing charged"); break
    default:
        what = item.fiscal && item.fiscal.document ? qsTr("receipt %1").arg(item.fiscal.document) : ""
    }
    return [pay, what].filter(function (s) { return s !== "" }).join(" · ")
}

// Explicația din capul detaliului (doar pentru ce nu e în regulă).
function explain(item) {
    switch (item.reason) {
    case "unprinted":
        return qsTr("Some tickets did not print. Print them below.")
    case "fiscal":
        return item.fiscal && item.fiscal.mesaj
            ? qsTr("The fiscal receipt did not print: %1").arg(item.fiscal.mesaj)
            : qsTr("The fiscal receipt did not print.")
    case "no_receipt":
        return qsTr("The sale is recorded, but no fiscal receipt was issued for it (the connection or the app stopped right after the sale). Issue it below.")
    case "pending":
        return qsTr("The server has not finished this sale yet. Refresh the list in a minute.")
    case "card_charged":
        return qsTr("The card was charged, but the sale is not on the server. Do not sell again; call the administrator.")
    case "unknown":
        return qsTr("There was no connection. When it is back, refresh the list to see whether the sale was recorded.")
    case "refused":
        return item.mesaj !== "" ? qsTr("The server did not record the sale: %1").arg(item.mesaj)
                                 : qsTr("The server did not record the sale.")
    case "card_declined":
        return (item.mesaj !== "" ? item.mesaj + "\n" : "") + qsTr("Nothing was charged.")
    case "card_cancelled":
        return qsTr("The card payment was cancelled; the money returns to the customer's card.")
    case "not_reached":
        return qsTr("The sale did not reach the server. Nothing was charged.")
    case "returned":
        return qsTr("All tickets of this sale were returned or cancelled.")
    }
    return ""
}

function seatsText(item) {
    var n = (item.locuri || []).length || (item.bilete || []).length
    return n > 0 ? qsTr("%n seat(s)", "", n) : ""
}
