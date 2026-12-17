import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../theme"
import "../components/controls" as Components
import "Gara.js" as Gara

// Locurile libere pe porțiunea de drum până la destinație. Nimic nu se rezervă aici:
// la vânzare locul poate fi deja luat de altă casă, iar atunci se alege altul.
Page {
    id: root

    property var day: Gara.today()
    property int destId: 0
    property string destName: ""
    property var trip: ({})

    property var seats: []
    property var selected: []
    property int requestId: 0
    property bool busy: false
    property string errorText: ""

    signal backRequested()
    signal continueRequested(var seats)

    function load() {
        root.busy = true
        root.errorText = ""
        root.seats = []
        root.selected = []
        root.requestId = gara.get("locuri", {
            zi: Gara.dayParam(root.day), codu: root.trip.codu, dest: root.destId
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

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: qsTr("Seats")
        onBackRequested: root.backRequested()
    }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            root.busy = false
            if (ok)
                root.seats = data.locuri
            else
                root.errorText = message
        }
    }

    Component.onCompleted: load()

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.bottomMargin: 12 + safeArea.bottom
        spacing: 10

        Label {
            text: root.trip.ora_plecare + " · " + Gara.routeName(root.trip.denumire)
            font.pixelSize: 15 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Label {
            text: qsTr("%1 → %2 · %3").arg(Gara.dayLabel(root.day)).arg(root.destName)
                                    .arg(Gara.money(root.trip.pret))
            font.pixelSize: 13 * Theme.fontScale
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            GridView {
                id: grid

                readonly property int columns: 5

                anchors.fill: parent
                clip: true
                cellWidth: Math.floor(width / columns)
                cellHeight: 64
                model: root.seats

                delegate: Item {
                    width: grid.cellWidth
                    height: grid.cellHeight

                    Rectangle {
                        id: seat

                        readonly property bool chosen: root.selected.indexOf(modelData.loc) >= 0

                        anchors.fill: parent
                        anchors.margins: 5
                        radius: 10
                        color: seat.chosen ? Theme.primary : Theme.surface
                        border.color: seat.chosen ? Theme.primary : Theme.border

                        Column {
                            anchors.centerIn: parent

                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.loc
                                font.pixelSize: 18 * Theme.fontScale
                                font.bold: true
                                color: seat.chosen ? "white" : Theme.textPrimary
                            }

                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: modelData.in_picioare
                                text: qsTr("standing")
                                font.pixelSize: 10 * Theme.fontScale
                                color: seat.chosen ? "white" : Theme.textSecondary
                            }
                        }

                        Components.TouchArea {
                            anchors.fill: parent
                            onClicked: root.toggle(modelData.loc)
                        }
                    }
                }
            }

            Components.LoadState {
                anchors.fill: parent
                busy: root.busy
                error: root.errorText
                empty: root.seats.length === 0
                emptyText: qsTr("No free seats on this part of the route.")
                onRetry: root.load()
            }
        }

        Label {
            text: root.selected.length === 0
                  ? qsTr("Tap the seats to sell")
                  : qsTr("Seats: %1").arg(root.selected.join(", "))
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Components.PrimaryButton {
            text: qsTr("Continue")
            enabled: root.selected.length > 0 && !root.busy
            Layout.fillWidth: true
            onClicked: root.continueRequested(root.selected.slice())
        }
    }
}
