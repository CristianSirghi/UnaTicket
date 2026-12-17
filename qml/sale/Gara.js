.pragma library

// Ajutoare comune pentru ecranele vânzării.

// Câte zile înainte se poate căuta. TCLC_DEST are cursele doar pentru câteva zile,
// restul arată pur și simplu lista goală.
var maxDaysAhead = 30

function today() {
    var d = new Date()
    return new Date(d.getFullYear(), d.getMonth(), d.getDate())
}

function addDays(d, n) {
    return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n)
}

function daysFromToday(d) {
    var t = today()
    var x = new Date(d.getFullYear(), d.getMonth(), d.getDate())
    return Math.round((x - t) / 86400000)
}

// Formatul cerut de PHP: DD.MM.YYYY
function dayParam(d) {
    return Qt.formatDate(d, "dd.MM.yyyy")
}

function dayLabel(d) {
    var n = daysFromToday(d)
    var s = Qt.formatDate(d, "dd.MM.yyyy")
    if (n === 0)
        return qsTr("Today, %1").arg(s)
    if (n === 1)
        return qsTr("Tomorrow, %1").arg(s)
    return Qt.formatDate(d, "ddd") + ", " + s
}

// Pentru căutare: fără diacritice, fără majuscule.
function fold(s) {
    s = String(s === undefined || s === null ? "" : s).toLowerCase().trim()
    var from = "ăâîșşțţ"
    var to = "aaisstt"
    var out = ""
    for (var i = 0; i < s.length; ++i) {
        var k = from.indexOf(s[i])
        out += k >= 0 ? to[k] : s[i]
    }
    return out
}

// "CHISINAU->TIRASPOL" se rupe pe rând la "-": săgeată cu spații, ca să se rupă între orașe.
function routeName(s) {
    return String(s === undefined || s === null ? "" : s).replace(/\s*->\s*/g, " → ")
}

function money(v) {
    if (v === null || v === undefined || v === "")
        return ""
    return Number(v).toFixed(2) + " lei"
}

// TAB-urile din textul biletului (CECU) sunt la fiecare 8 coloane.
function expandTabs(line) {
    var out = ""
    for (var i = 0; i < line.length; ++i) {
        if (line[i] === "\t") {
            var n = 8 - (out.length % 8)
            for (var k = 0; k < n; ++k)
                out += " "
        } else if (line[i] !== "\r") {
            out += line[i]
        }
    }
    return out
}

// Textul biletului pentru ecran: TAB-urile desfăcute.
function ticketPreview(text) {
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; ++i)
        lines[i] = expandTabs(lines[i])
    return lines.join("\n")
}

// Documentul pentru imprimanta SmartOne: fiecare rând cu font de lățime fixă (stilul M).
function ticketDocument(text) {
    var lines = String(text || "").split("\n")
    // rândurile goale de la final doar risipesc hârtie
    while (lines.length > 0 && lines[lines.length - 1].trim() === "")
        lines.pop()
    for (var i = 0; i < lines.length; ++i)
        lines[i] = "M|" + expandTabs(lines[i])
    return lines.join("\n")
}
