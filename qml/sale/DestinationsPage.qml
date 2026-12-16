import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../theme"
import "../components/controls" as Components
import "Gara.js" as Gara

// Primul pas al vânzării: ziua plecării și destinația.
Page {
    id: root

    property var day: Gara.today()
    property var destinations: []
    property int requestId: 0
    property bool busy: false
    property string errorText: ""

    signal destinationChosen(var day, int destId, string destName)
    signal backRequested()
    signal logoutRequested()

    readonly property var filtered: {
        var q = Gara.fold(searchField.displayText)
        if (q === "")
            return root.destinations
        var out = []
        for (var i = 0; i < root.destinations.length; ++i) {
            if (Gara.fold(root.destinations[i].denumire).indexOf(q) >= 0)
                out.push(root.destinations[i])
        }
        return out
    }

    function load() {
        root.busy = true
        root.errorText = ""
        root.destinations = []
        root.requestId = gara.get("destinatii", { zi: Gara.dayParam(root.day) })
    }

    function shiftDay(delta) {
        var d = Gara.addDays(root.day, delta)
        if (Gara.daysFromToday(d) < 0 || Gara.daysFromToday(d) > Gara.maxDaysAhead)
            return
        root.day = d
        root.load()
    }

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: qsTr("Destination")
        onBackRequested: root.backRequested()
        trailing: Component {
            Label {
                text: qsTr("Log out")
                color: Theme.primary
                font.pixelSize: 15 * Theme.fontScale
                font.bold: true
                padding: 8

                Components.TouchArea {
                    anchors.fill: parent
                    onClicked: root.logoutRequested()
                }
            }
        }
    }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            root.busy = false
            if (ok)
                root.destinations = data.destinatii
            else
                root.errorText = message
        }
    }

    Component.onCompleted: load()

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 10

        Label {
            text: qsTr("%1 · casa %2").arg(gara.cashierName).arg(gara.casa)
            color: Theme.textSecondary
            font.pixelSize: 13 * Theme.fontScale
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        // Ziua plecării
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 12
            color: Theme.surface
            border.color: Theme.border

            RowLayout {
                anchors.fill: parent

                DayArrow {
                    text: "‹"
                    enabled: Gara.daysFromToday(root.day) > 0
                    onClicked: root.shiftDay(-1)
                }

                Label {
                    text: Gara.dayLabel(root.day)
                    font.pixelSize: 17 * Theme.fontScale
                    font.bold: true
                    color: Theme.textPrimary
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                }

                DayArrow {
                    text: "›"
                    enabled: Gara.daysFromToday(root.day) < Gara.maxDaysAhead
                    onClicked: root.shiftDay(1)
                }
            }
        }

        Components.FormField {
            id: searchField

            Layout.fillWidth: true
            placeholderText: qsTr("Search destination")
            inputMethodHints: Qt.ImhNoPredictiveText
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: list

                anchors.fill: parent
                clip: true
                spacing: 6
                model: root.filtered
                bottomMargin: 12 + safeArea.bottom

                delegate: Rectangle {
                    width: list.width
                    implicitHeight: 54
                    radius: 10
                    color: Theme.surface
                    border.color: Theme.border

                    Label {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        text: modelData.denumire
                        font.pixelSize: 16 * Theme.fontScale
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                    }

                    Components.TouchArea {
                        anchors.fill: parent
                        onClicked: root.destinationChosen(root.day, modelData.id, modelData.denumire)
                    }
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
        }
    }

    component DayArrow: Label {
        id: arrow

        signal clicked()

        Layout.preferredWidth: 56
        Layout.fillHeight: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: 30
        color: Theme.primary
        opacity: arrow.enabled ? 1 : 0.25

        Components.TouchArea {
            anchors.fill: parent
            enabled: arrow.enabled
            onClicked: arrow.clicked()
        }
    }
}
