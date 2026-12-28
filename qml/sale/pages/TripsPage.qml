import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components/notices" as SaleUi
import "../components/trips" as SaleUi
import "../Gara.js" as Gara

// Al doilea pas: cu ce autobuz merge pasagerul spre stația aleasă.
// Orar pe 2 coloane (plăcuța e în components/TripTile); o atingere pe o cursă duce direct la locuri.
// La întârzieri decide dispecerul, nu ceasul: cursa căreia i-a trecut ora se vinde mai departe
// („Întârzie”) până o marchează plecată sau suspendată, cel mult o oră după orar.
// Cele plecate stau strânse sus, într-un rând care le poate arăta.
// Prețul e orientativ (fără reduceri și bagaj); suma exactă vine din calculul vânzării.
Page {
    id: root

    property var day: Gara.today()
    property int destId: 0
    property string destName: ""

    property var trips: []
    property int requestId: 0
    property bool busy: false
    // tras în jos: cursele rămân pe ecran până vine răspunsul
    property bool refreshing: false
    // cererea pornită singură (AutoRefresh): fără cerc, iar o nereușită nu se anunță
    property bool silent: false
    property string errorText: ""
    // de ce s-a întors vânzarea aici (cursa nu se mai vinde); se spune după reîncărcare
    property string notice: ""
    property bool showDeparted: false
    // cât se mai vinde după ora din orar: regula bazei (T1RUTA_M.DATIVINZSTOP = ora + 1 h).
    // Serverul n-o mai trimite după aceea; aici contează pentru lista rămasă deschisă
    readonly property int lateSaleMs: 60 * 60 * 1000
    // ora curentă, reîmprospătată la 30 s, ca o cursă să treacă singură la „întârzie” și „plecate”
    property var now: new Date()

    signal tripChosen(var trip)
    signal backRequested()

    readonly property bool isToday: Gara.daysFromToday(root.day) === 0

    // „DD.MM.YYYY HH24:MI” din PHP
    function departure(trip) {
        var m = /^(\d\d)\.(\d\d)\.(\d{4}) (\d\d):(\d\d)$/.exec(trip.plecare || "")
        return m ? new Date(+m[3], +m[2] - 1, +m[1], +m[4], +m[5]) : null
    }

    function isDeparted(trip) {
        if (trip.stare === "P")
            return true
        var d = root.departure(trip)
        return d !== null && root.now - d > root.lateSaleMs
    }

    // ora din orar a trecut, dar dispecerul n-a marcat plecarea
    function isLate(trip) {
        var d = root.departure(trip)
        return d !== null && d < root.now && !root.isDeparted(trip)
    }

    readonly property var departed: root.trips.filter(function (t) { return root.isDeparted(t) })
    readonly property var upcoming: root.trips.filter(function (t) { return !root.isDeparted(t) })

    function load() {
        root.busy = true
        root.errorText = ""
        root.trips = []
        root.showDeparted = false
        root.request()
    }

    function refresh() {
        root.refreshing = true
        root.request()
    }

    function reloadFor(message) {
        root.notice = message
        root.refresh()
    }

    function request() {
        root.silent = false
        fresh.mark()
        root.requestId = gara.get("curse", { zi: Gara.dayParam(root.day), dest: root.destId })
    }

    // Pe tăcute: locurile rămase și cursele marcate între timp de dispecer.
    function freshen() {
        if (root.busy || root.refreshing)
            return
        // aceeași zi, obiect nou: după miezul nopții antetul nu mai scrie „Azi”
        root.day = Gara.addDays(root.day, 0)
        root.request()
        root.silent = true
    }

    // Cursele noi; actualizate pe tăcute, orarul rămâne derulat unde era.
    function show(trips, keepPosition) {
        if (keepPosition && JSON.stringify(trips) === JSON.stringify(root.trips))
            return
        var y = grid.contentY
        root.trips = trips
        if (keepPosition) {
            grid.forceLayout()
            grid.contentY = y
            grid.returnToBounds()
        }
    }

    background: Rectangle { color: Theme.background }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            var quiet = root.refreshing && root.trips.length > 0
            var silent = root.silent
            root.busy = false
            root.refreshing = false
            root.silent = false
            root.now = new Date()
            if (root.notice !== "")
                pull.say(root.notice, true)
            root.notice = ""
            if (ok) {
                root.show(data.curse, silent)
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

    Timer {
        interval: 30000
        repeat: true
        running: root.isToday && root.trips.length > 0
        onTriggered: root.now = new Date()
    }

    Component.onCompleted: load()

    Components.AutoRefresh {
        id: fresh

        pageActive: root.StackView.status === StackView.Active
        onDue: root.freshen()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: safeArea.top + 12
        spacing: 0

        // capul: înapoi, stația, ziua
        RowLayout {
            spacing: 12
            Layout.fillWidth: true

            Components.BackButton {
                color: Theme.textPrimary
                onClicked: root.backRequested()
            }

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true

                Label {
                    text: root.destName
                    font.pixelSize: 20 * Theme.fontScale
                    font.bold: true
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: Gara.dayLabel(root.day)
                    font.pixelSize: 13 * Theme.fontScale
                    color: Gara.daysFromToday(root.day) === 0 ? Theme.textSecondary : Theme.primary
                    font.bold: Gara.daysFromToday(root.day) !== 0
                    Layout.fillWidth: true
                }
            }
        }

        // fără rețea nu se vinde; banda dispare singură când revine
        SaleUi.OfflineBanner {
            Layout.fillWidth: true
            Layout.topMargin: visible ? 10 : 0
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 14

            GridView {
                id: grid

                readonly property int gap: 8

                anchors.fill: parent
                anchors.rightMargin: -gap
                clip: true
                cellWidth: width / 2
                cellHeight: 132 * Theme.fontScale
                bottomMargin: 12 + safeArea.bottom
                model: (root.showDeparted ? root.departed : []).concat(root.upcoming)

                header: Item {
                    width: grid.width - grid.gap
                    height: departedRow.visible ? departedRow.height + grid.gap : 0

                    Rectangle {
                        id: departedRow

                        visible: root.departed.length > 0
                        width: parent.width
                        height: 40
                        radius: 10
                        color: "transparent"
                        border.color: Theme.border

                        // săgeata e PNG, nu caracter: unele Android-uri n-au glifa ▾ în font
                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.showDeparted ? qsTr("Hide departed") : qsTr("%n departed", "", root.departed.length)
                                font.pixelSize: 13 * Theme.fontScale
                                color: Theme.textSecondary
                            }

                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                source: "qrc:/icons/chevron.png"
                                width: 16
                                height: 16
                                sourceSize.width: 32
                                sourceSize.height: 32
                                rotation: root.showDeparted ? -90 : 90
                                smooth: true
                            }
                        }

                        Components.TouchArea {
                            anchors.fill: parent
                            onClicked: root.showDeparted = !root.showDeparted
                        }
                    }
                }

                delegate: Item {
                    width: grid.cellWidth
                    height: grid.cellHeight

                    SaleUi.TripTile {
                        anchors.fill: parent
                        anchors.rightMargin: grid.gap
                        anchors.bottomMargin: grid.gap
                        trip: modelData
                        departed: root.isDeparted(modelData)
                        late: root.isLate(modelData)
                        onClicked: root.tripChosen(modelData)
                    }
                }
            }

            Components.LoadState {
                anchors.fill: parent
                busy: root.busy
                error: root.errorText
                empty: root.trips.length === 0
                emptyText: qsTr("No trips to this destination on this day.")
                onRetry: root.load()
            }

            Components.PullRefresh {
                id: pull

                anchors.fill: parent
                target: grid
                busy: root.refreshing
                onRefresh: root.refresh()
            }

            Label {
                anchors.centerIn: parent
                width: parent.width - 32
                visible: !root.busy && root.errorText === "" && root.trips.length > 0
                         && root.upcoming.length === 0 && !root.showDeparted
                text: qsTr("All trips to this destination have left today.")
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.pixelSize: 15 * Theme.fontScale
                color: Theme.textSecondary
            }
        }
    }
}
