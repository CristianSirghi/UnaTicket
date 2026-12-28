import QtQuick 2.15

// Când se învechește o listă: `due()` vine după `every` cât pagina e pe ecran, și la întoarcerea
// pe ea (altă pagină, ecranul terminalului stins) dacă lista are peste `minAge`. Pagina cheamă
// `mark()` la fiecare cerere trimisă, reușită sau nu, ca fără rețea să nu întrebe întruna.
Item {
    id: root

    // pagina e cea de sus din stivă
    property bool pageActive: false
    property int minAge: 60 * 1000
    property int every: 5 * 60 * 1000

    readonly property bool watching: root.pageActive && Qt.application.state === Qt.ApplicationActive
    property double markedAt: 0

    signal due()

    function mark() {
        root.markedAt = Date.now()
    }

    function check(age) {
        var passed = Date.now() - root.markedAt
        // ceasul dat înapoi (passed negativ) nu trebuie să oprească actualizarea
        if (root.markedAt > 0 && (passed >= age || passed < 0))
            root.due()
    }

    onWatchingChanged: {
        if (root.watching)
            root.check(root.minAge)
    }

    Timer {
        interval: 30000
        repeat: true
        running: root.watching
        onTriggered: root.check(root.every)
    }
}
