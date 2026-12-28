.pragma library

// Încasarea în numerar, fără interfață: ce scrie casierul pe calculator (un text ca „65.4”),
// bancnotele propuse și restul. Sumele se compară în bani întregi, ca 0.1 + 0.2 să nu dea
// 0.30000000000000004.

var MAX_DIGITS = 6      // lei; 999 999 e mult peste orice vânzare
var MAX_DECIMALS = 1    // baza și bonul țin suma primită cu o zecimală; altfel restul ar diferi
var BILLS = [5, 10, 20, 50, 100, 200, 500, 1000]

function cents(v) {
    return Math.round(Number(v) * 100)
}

// Textul de pe calculator după o tastă ("0"–"9" sau "."). Ce nu are sens nu schimbă nimic:
// al doilea punct, a doua zecimală, a șaptea cifră de lei.
function press(text, key) {
    var dot = text.indexOf(".")
    if (key === ".") {
        if (dot >= 0)
            return text
        return (text === "" ? "0" : text) + "."
    }
    if (dot >= 0) {
        if (text.length - dot - 1 >= MAX_DECIMALS)
            return text
        return text + key
    }
    if (text === "0")
        return key          // fără zerouri în față
    if (text.length >= MAX_DIGITS)
        return text
    return text + key
}

function backspace(text) {
    return text.length > 0 ? text.slice(0, -1) : ""
}

// Suma de pe calculator, sau -1 cât timp e goală.
function value(text) {
    if (text === "")
        return -1
    var v = parseFloat(text)
    return isNaN(v) ? -1 : v
}

// O sumă pusă pe calculator (o bancnotă atinsă): „100”, „65.4”.
function textOf(v) {
    var c = cents(v)
    var lei = Math.floor(c / 100)
    var bani = c % 100
    if (bani === 0)
        return String(lei)
    return lei + "." + (bani % 10 === 0 ? String(bani / 10) : (bani < 10 ? "0" : "") + bani)
}

// Ce se poate primi dintr-o atingere: suma rotunjită în sus la leu (dacă are bani), apoi
// bancnotele mai mari decât ea. Pe producție se primesc cel mai des 100, 200 și 50 de lei.
function quickAmounts(total, count) {
    var out = []
    var round = Math.ceil(cents(total) / 100)
    if (round * 100 > cents(total))
        out.push(round)
    for (var i = 0; i < BILLS.length && out.length < count; ++i)
        if (BILLS[i] > round)
            out.push(BILLS[i])
    return out
}

function enough(received, total) {
    return received >= 0 && cents(received) >= cents(total)
}

// Restul, în lei (cu bani), sau -1 dacă primit e gol.
function change(received, total) {
    if (received < 0)
        return -1
    return (cents(received) - cents(total)) / 100
}
