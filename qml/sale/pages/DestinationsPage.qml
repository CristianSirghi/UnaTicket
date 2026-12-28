import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components/headers" as SaleUi
import "../components/notices" as SaleUi
import "../components/sheets" as SaleUi
import "../components/trips" as SaleUi
import "../Gara.js" as Gara
import ".." as SaleData

// Primul pas al vânzării: destinația (și ziua, din pastila de sus).
// Căutarea e calea principală, ca în CASA; deasupra listei, plăcile cu destinațiile vândute
// des pe acest aparat. Destinațiile fără plecări rămase stau la sfârșit, cu gri. Piesele stau în ../components/, memoria frecventelor în ../FrequentDestinations.
Page {
    id: root

    property var day: Gara.today()
    property var destinations: []
    property int requestId: 0
    property bool busy: false
    // tras în jos: lista rămâne pe ecran până vine răspunsul („următoarea” se învechește)
    property bool refreshing: false
    // cererea pornită singură (AutoRefresh): fără cerc, iar o nereușită nu se anunță
    property bool silent: false
    property string errorText: ""

    signal destinationChosen(var day, int destId, string destName)
    signal backRequested()
    signal logoutRequested()
    signal historyRequested()
    signal settingsRequested()

    readonly property bool searching: searchField.displayText !== "" || searchField.activeFocus

    readonly property bool isToday: Gara.daysFromToday(root.day) === 0

    // Cele fără plecări rămase (azi totul a plecat) merg la sfârșit, în ordinea alfabetică.
    readonly property var filtered: {
        var q = Gara.fold(searchField.displayText)
        var open = []
        var gone = []
        for (var i = 0; i < root.destinations.length; ++i) {
            var d = root.destinations[i]
            if (q !== "" && Gara.fold(d.denumire).indexOf(q) < 0)
                continue
            if (d.urmatoarea)
                open.push(d)
            else
                gone.push(d)
        }
        return open.concat(gone)
    }

    function load() {
        root.busy = true
        root.errorText = ""
        root.destinations = []
        root.request()
    }

    function refresh() {
        root.refreshing = true
        root.request()
    }

    function request() {
        root.silent = false
        fresh.mark()
        root.requestId = gara.get("destinatii", { zi: Gara.dayParam(root.day) })
    }

    // Terminalul rămâne pornit de pe o zi pe alta: ziua trecută devine cea de azi. Altfel lista se
    // actualizează pe tăcute (următoarea plecare, cursele marcate de dispecer).
    function freshen() {
        if (root.busy || root.refreshing)
            return
        if (Gara.daysFromToday(root.day) < 0) {
            root.day = Gara.today()
            root.load()
            return
        }
        // aceeași zi, obiect nou: după miezul nopții „Mâine” devine „Azi” și pe ecran
        root.day = Gara.addDays(root.day, 0)
        root.request()
        root.silent = true
    }

    // Lista nouă; actualizată pe tăcute, rămâne derulată unde era.
    function show(destinations, keepPosition) {
        if (keepPosition && JSON.stringify(destinations) === JSON.stringify(root.destinations))
            return
        var y = list.contentY
        root.destinations = destinations
        if (keepPosition) {
            list.forceLayout()
            list.contentY = y
            list.returnToBounds()
        }
    }

    function choose(d) {
        frequent.record(d.id)
        root.destinationChosen(root.day, d.id, Gara.placeName(d.denumire))
    }

    background: Rectangle { color: Theme.background }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            var quiet = root.refreshing && root.destinations.length > 0
            var silent = root.silent
            root.busy = false
            root.refreshing = false
            root.silent = false
            if (ok) {
                root.show(data.destinatii, silent)
                root.errorText = ""
            } else if (silent) {
                return
            } else if (quiet) {
                pull.say(qsTr("Not updated: %1").arg(message), true)
            } else {
                root.errorText = message
            }
        }
    }

    Component.onCompleted: load()

    Components.AutoRefresh {
        id: fresh

        pageActive: root.StackView.status === StackView.Active
        onDue: root.freshen()
    }

    SaleData.FrequentDestinations {
        id: frequent
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: safeArea.top + 12
        spacing: 0

        SaleUi.CashierHeader {
            Layout.fillWidth: true
            dayText: Gara.dayShort(root.day)
            otherDay: Gara.daysFromToday(root.day) !== 0
            onDayRequested: daySheet.open()
            onProfileRequested: profileSheet.open()
        }

        // fără rețea nu se vinde; banda dispare singură când revine
        SaleUi.OfflineBanner {
            Layout.fillWidth: true
            Layout.topMargin: visible ? 10 : 0
        }

        Components.SearchField {
            id: searchField

            placeholderText: qsTr("Search destination")
            Layout.fillWidth: true
            Layout.topMargin: 16
        }

        SaleUi.FrequentTiles {
            destinations: root.searching ? [] : frequent.top(root.destinations, 4)
            today: root.isToday
            Layout.fillWidth: true
            Layout.topMargin: 12
            onChosen: root.choose(destination)
        }

        // toată lista, pe un singur card alb
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 12
            Layout.bottomMargin: 12 + safeArea.bottom
            radius: 14
            color: Theme.surface
            border.color: Theme.border

            ListView {
                id: list

                anchors.fill: parent
                anchors.margins: 1
                topMargin: 4
                bottomMargin: 4
                clip: true
                model: root.filtered

                delegate: SaleUi.DestinationRow {
                    width: list.width
                    destination: modelData
                    today: root.isToday
                    last: index === list.count - 1
                    onClicked: root.choose(modelData)
                }
            }

            Components.LoadState {
                anchors.fill: parent
                busy: root.busy
                error: root.errorText
                empty: root.filtered.length === 0
                emptyText: root.destinations.length === 0
                           ? qsTr("No trips for sale on this day.")
                           : qsTr("Nothing found.")
                onRetry: root.load()
            }

            Components.PullRefresh {
                id: pull

                anchors.fill: parent
                target: list
                busy: root.refreshing
                onRefresh: root.refresh()
            }
        }
    }

    Components.ConfirmDialog {
        id: logoutDialog

        title: qsTr("Log out?")
        text: qsTr("To sell again you will need to enter your password.")
        acceptText: qsTr("Log out")
        danger: true
        onAccepted: root.logoutRequested()
    }

    SaleUi.ProfileSheet {
        id: profileSheet

        onHistoryRequested: root.historyRequested()
        onSettingsRequested: root.settingsRequested()
        onLogoutRequested: logoutDialog.open()
    }

    SaleUi.DaySheet {
        id: daySheet

        selected: root.day
        onChosen: {
            if (Gara.daysFromToday(day) === Gara.daysFromToday(root.day))
                return
            root.day = day
            root.load()
        }
    }
}
