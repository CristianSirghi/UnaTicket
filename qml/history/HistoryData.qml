import QtQuick 2.15
import "History.js" as History
import "../sale/Gara.js" as Gara

// Vânzările casierului pe acest aparat într-o zi: lista serverului („istoric”) plus jurnalul de
// pe aparat (saleLog), unite în History.js. Fără legătură rămân doar cele de pe aparat.
QtObject {
    id: root

    property var day: Gara.today()
    // lista serverului; null cât nu a venit (sau nu poate veni)
    property var serverRows: null
    property bool busy: false
    // de ce n-a venit; serverRows rămâne cea de dinainte, dacă era pentru aceeași zi
    property string error: ""
    property int requestId: 0

    // toate, unite; se refac și când jurnalul local se schimbă (bon tipărit, card anulat)
    readonly property var items: {
        var rev = saleLog.revision
        return History.merge(root.serverRows, saleLog.attempts(Gara.dayParam(root.day)),
                             function (id) { return saleLog.fiscalFor(id) },
                             { fiscalRequired: fiscal.required, since: fiscal.trackedSince,
                               pendingSaleId: fiscal.hasPending ? fiscal.pendingSaleId : 0 })
    }

    function load() {
        root.busy = true
        root.error = ""
        root.requestId = gara.get("istoric", { zi: Gara.dayParam(root.day) })
    }

    function setDay(d) {
        root.day = d
        root.serverRows = null
        root.load()
    }

    function find(opId) {
        for (var i = 0; i < root.items.length; ++i) {
            if (root.items[i].op_id === opId)
                return root.items[i]
        }
        return null
    }

    property Connections replies: Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            root.busy = false
            if (ok) {
                root.serverRows = data.vanzari || []
            } else {
                root.error = message
            }
        }
    }
}
