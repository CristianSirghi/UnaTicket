import QtQuick 2.15
import Qt.labs.settings 1.0

// Destinațiile vândute des pe acest aparat, ținute local (nimic în bază).
// record(id) la fiecare destinație aleasă; top(lista, n) le scoate pe cele mai vândute
// care sunt și în lista zilei.
QtObject {
    id: root

    // { "<id>": { n: vânzări, t: ultima dată (ms) } }
    property string json: "{}"

    readonly property int maxKept: 60

    function load() {
        try {
            var o = JSON.parse(root.json)
            return (o && typeof o === "object") ? o : {}
        } catch (e) {
            return {}
        }
    }

    function record(id) {
        var o = root.load()
        var k = String(id)
        var e = o[k] || { n: 0, t: 0 }
        o[k] = { n: e.n + 1, t: Date.now() }

        // păstrăm doar cele mai folosite, să nu crească la nesfârșit
        var keys = Object.keys(o)
        if (keys.length > root.maxKept) {
            keys.sort(function (a, b) { return o[b].n - o[a].n || o[b].t - o[a].t })
            var kept = {}
            for (var i = 0; i < root.maxKept; ++i)
                kept[keys[i]] = o[keys[i]]
            o = kept
        }
        root.json = JSON.stringify(o)
    }

    function top(destinations, count) {
        var o = root.load()
        var found = []
        for (var i = 0; i < destinations.length; ++i) {
            var e = o[String(destinations[i].id)]
            if (e)
                found.push({ d: destinations[i], n: e.n, t: e.t })
        }
        found.sort(function (a, b) { return b.n - a.n || b.t - a.t })
        var out = []
        for (var j = 0; j < found.length && j < count; ++j)
            out.push(found[j].d)
        return out
    }

    property Settings _persist: Settings {
        category: "frequentDestinations"
        property alias json: root.json
    }
}
