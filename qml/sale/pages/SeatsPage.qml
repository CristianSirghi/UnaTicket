import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components/headers" as SaleUi
import "../components/notices" as SaleUi
import "../components/trips" as SaleUi
import "../Gara.js" as Gara

// Al treilea pas: locurile. Schema 2+2 (components/SeatMap) arată tot autobuzul: libere, rezervate,
// ocupate, nevândabile (rezervatul e doar afișaj, nu se vinde); „Primul liber” alege dintr-o atingere. Nimic nu se rezervă aici: la vânzare
// locul poate fi deja luat de altă casă, iar atunci se alege altul.
Page {
    id: root

    property var day: Gara.today()
    property int destId: 0
    property string destName: ""
    property var trip: ({})

    // toate locurile: [{ loc, liber, vandabil, in_picioare, rezervat }]
    property var seats: []
    property var selected: []
    property int requestId: 0
    property bool busy: false
    // tras în jos: schema rămâne pe ecran până vine răspunsul
    property bool refreshing: false
    property string errorText: ""
    // de ce s-a întors vânzarea aici (locul s-a vândut între timp); se spune după reîncărcare
    property string notice: ""

    signal backRequested()
    signal continueRequested(var seats)

    readonly property var freeSeats: root.seats.filter(function (s) {
        return s.liber === true && s.vandabil !== false
    })
    readonly property int sellableCount: root.seats.filter(function (s) {
        return s.vandabil !== false
    }).length

    function load() {
        root.busy = true
        root.errorText = ""
        root.seats = []
        root.selected = []
        root.requestId = gara.get("locuri", {
            zi: Gara.dayParam(root.day), codu: root.trip.codu, dest: root.destId
        })
    }

    // tras în jos: casa de la birou vinde în paralel, deci locurile se pot schimba între timp
    function refresh() {
        root.refreshing = true
        root.requestId = gara.get("locuri", {
            zi: Gara.dayParam(root.day), codu: root.trip.codu, dest: root.destId
        })
    }

    // Serverul a refuzat vânzarea: schema se reîncarcă, iar locurile încă libere rămân alese.
    function reloadFor(message) {
        root.notice = message
        root.refresh()
    }

    // după actualizare rămân alese doar locurile încă libere; cele vândute între timp se spun
    function keepFreeSelected() {
        var free = root.freeSeats.map(function (s) { return s.loc })
        var lost = root.selected.filter(function (l) { return free.indexOf(l) < 0 })
        if (lost.length === 0)
            return
        root.selected = root.selected.filter(function (l) { return free.indexOf(l) >= 0 })
        pull.say(qsTr("Seat(s) %1 no longer free.", "", lost.length).arg(lost.join(", ")), true)
    }

    // PHP-ul vechi trimite doar „locuri” (cele libere); cel nou și „toate”.
    function fromReply(data) {
        if (data.toate)
            return data.toate
        return (data.locuri || []).map(function (l) {
            return { loc: l.loc, in_picioare: l.in_picioare, liber: true, vandabil: true }
        })
    }

    function toggle(loc) {
        var s = root.selected.slice()
        var i = s.indexOf(loc)
        if (i >= 0)
            s.splice(i, 1)
        else
            s.push(loc)
        s.sort(function (a, b) { return a - b })
        root.selected = s
    }

    // cel mai mic loc liber neales; întâi pe scaune, apoi în picioare
    function pickFirstFree() {
        var pass = [false, true]
        for (var p = 0; p < pass.length; ++p) {
            for (var i = 0; i < root.freeSeats.length; ++i) {
                var s = root.freeSeats[i]
                if (!!s.in_picioare === pass[p] && root.selected.indexOf(s.loc) < 0) {
                    root.toggle(s.loc)
                    return
                }
            }
        }
    }

    background: Rectangle { color: Theme.background }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            var quiet = root.refreshing && root.seats.length > 0
            if (root.notice !== "")
                pull.say(root.notice, true)
            root.notice = ""
            root.busy = false
            root.refreshing = false
            if (ok) {
                root.errorText = ""
                root.seats = root.fromReply(data)
                root.keepFreeSelected()
            } else if (quiet) {
                pull.say(qsTr("Not updated: %1").arg(message), true)
            } else {
                root.errorText = message
            }
        }
    }

    Component.onCompleted: load()

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: safeArea.top + 12
        anchors.bottomMargin: 12 + safeArea.bottom
        spacing: 0

        // capul: înapoi, ora și stația, ruta și prețul
        SaleUi.TripHeader {
            trip: root.trip
            destName: root.destName
            day: root.day
            showPrice: true
            Layout.fillWidth: true
            onBackRequested: root.backRequested()
        }

        // fără rețea nu se vinde; banda dispare singură când revine
        SaleUi.OfflineBanner {
            Layout.fillWidth: true
            Layout.topMargin: visible ? 10 : 0
        }

        // câte sunt libere și „Primul liber”
        RowLayout {
            visible: root.seats.length > 0
            spacing: 8
            Layout.fillWidth: true
            Layout.topMargin: 14

            Label {
                text: root.freeSeats.length === 0
                      ? qsTr("No free seats on this part of the route.")
                      : qsTr("<b>%1</b> free of %2").arg(root.freeSeats.length).arg(root.sellableCount)
                textFormat: Text.StyledText
                wrapMode: Text.WordWrap
                font.pixelSize: 14 * Theme.fontScale
                color: Theme.textSecondary
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: firstLabel.implicitWidth + 26
                radius: 17
                color: "transparent"
                border.color: Theme.primary
                opacity: root.freeSeats.length > root.selected.length ? 1 : 0.4

                Label {
                    id: firstLabel

                    anchors.centerIn: parent
                    text: qsTr("First free")
                    font.pixelSize: 13 * Theme.fontScale
                    font.bold: true
                    color: Theme.primary
                }

                Components.TouchArea {
                    anchors.fill: parent
                    enabled: root.freeSeats.length > root.selected.length
                    onClicked: root.pickFirstFree()
                }
            }
        }

        // schema, pe un card alb care se derulează la autobuzele mari
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 10
            radius: 14
            color: Theme.surface
            border.color: Theme.border

            Flickable {
                id: flick

                anchors.fill: parent
                anchors.margins: 1
                clip: true
                contentWidth: width
                contentHeight: mapColumn.height + 28

                Column {
                    id: mapColumn

                    x: 14
                    y: 10
                    width: flick.width - 28
                    spacing: 8
                    visible: root.seats.length > 0

                    // fără conturul autobuzului: doar unde e fața, ca să se știe încotro e șoferul
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 4

                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            source: "qrc:/icons/chevron.png"
                            width: 14
                            height: 14
                            sourceSize.width: 28
                            sourceSize.height: 28
                            rotation: -90
                            smooth: true
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("front")
                            font.pixelSize: 11 * Theme.fontScale
                            color: Theme.textSecondary
                        }
                    }

                    SaleUi.SeatMap {
                        width: parent.width
                        seats: root.seats
                        selected: root.selected
                        onToggled: root.toggle(loc)
                    }
                }

                ScrollIndicator.vertical: ScrollIndicator { }
            }

            Components.LoadState {
                anchors.fill: parent
                busy: root.busy
                error: root.errorText
                empty: root.seats.length === 0
                emptyText: qsTr("No free seats on this part of the route.")
                onRetry: root.load()
            }

            Components.PullRefresh {
                id: pull

                anchors.fill: parent
                target: flick
                busy: root.refreshing
                onRefresh: root.refresh()
            }
        }

        SaleUi.SeatLegend {
            visible: root.seats.length > 0
            Layout.fillWidth: true
            Layout.topMargin: 10
        }

        Components.PrimaryButton {
            // până la 4 locuri le scrie pe nume; mai multe nu încap, deci doar câte sunt
            text: root.selected.length === 0
                  ? qsTr("Choose seats")
                  : root.selected.length <= 4
                    ? qsTr("Continue · %n seat(s): %1", "", root.selected.length).arg(root.selected.join(", "))
                    : qsTr("Continue · %n seats", "", root.selected.length)
            enabled: root.selected.length > 0 && !root.busy
            Layout.fillWidth: true
            Layout.topMargin: 10
            onClicked: root.continueRequested(root.selected.slice())
        }
    }
}
