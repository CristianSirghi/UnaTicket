import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components" as SaleUi
import "../Gara.js" as Gara

// Al treilea pas: locurile. Schema 2+2 (components/SeatMap) arată tot autobuzul: libere, ocupate,
// nevândabile; „Primul liber” alege dintr-o atingere. Nimic nu se rezervă aici: la vânzare
// locul poate fi deja luat de altă casă, iar atunci se alege altul.
Page {
    id: root

    property var day: Gara.today()
    property int destId: 0
    property string destName: ""
    property var trip: ({})

    // toate locurile: [{ loc, liber, vandabil, in_picioare }]
    property var seats: []
    property var selected: []
    property int requestId: 0
    property bool busy: false
    property string errorText: ""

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
            root.busy = false
            if (ok)
                root.seats = root.fromReply(data)
            else
                root.errorText = message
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
                    text: (root.trip.ora_plecare || "") + " · " + root.destName
                    font.pixelSize: 19 * Theme.fontScale
                    font.bold: true
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: Gara.placeName(Gara.routeName(root.trip.denumire)) + " · " + Gara.money(root.trip.pret)
                    font.pixelSize: 13 * Theme.fontScale
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    visible: Gara.daysFromToday(root.day) !== 0
                    text: Gara.dayLabel(root.day)
                    font.pixelSize: 13 * Theme.fontScale
                    font.bold: true
                    color: Theme.primary
                    Layout.fillWidth: true
                }
            }
        }

        // câte sunt libere și „Primul liber”
        RowLayout {
            visible: root.seats.length > 0
            spacing: 8
            Layout.fillWidth: true
            Layout.topMargin: 14

            Label {
                text: qsTr("<b>%1</b> free of %2").arg(root.freeSeats.length).arg(root.sellableCount)
                textFormat: Text.StyledText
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
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: mapColumn

                    x: 14
                    y: 10
                    width: flick.width - 28
                    spacing: 8
                    visible: root.seats.length > 0

                    // fără conturul autobuzului: doar unde e fața, ca să se știe încotro e șoferul
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "▲ " + qsTr("front")
                        font.pixelSize: 11 * Theme.fontScale
                        color: Theme.textSecondary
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
                empty: root.freeSeats.length === 0
                emptyText: qsTr("No free seats on this part of the route.")
                onRetry: root.load()
            }
        }

        // legenda
        RowLayout {
            visible: root.seats.length > 0
            spacing: 16
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10

            Repeater {
                model: [
                    { text: qsTr("free"), fill: Theme.surface, line: Theme.textSecondary },
                    { text: qsTr("selected"), fill: Theme.primary, line: Theme.primary },
                    { text: qsTr("taken"), fill: Theme.border, line: Theme.border }
                ]

                RowLayout {
                    spacing: 5

                    Rectangle {
                        Layout.preferredWidth: 14
                        Layout.preferredHeight: 14
                        radius: 4
                        color: modelData.fill
                        border.color: modelData.line
                    }

                    Label {
                        text: modelData.text
                        font.pixelSize: 12 * Theme.fontScale
                        color: Theme.textSecondary
                    }
                }
            }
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
