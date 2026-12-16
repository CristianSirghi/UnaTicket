import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../theme"
import "../components/controls" as Components
import "Gara.js" as Gara

// Cursele spre destinația aleasă. Prețul e orientativ (fără reduceri și bagaj);
// suma exactă vine din calculul vânzării.
Page {
    id: root

    property var day: Gara.today()
    property int destId: 0
    property string destName: ""

    property var trips: []
    property int requestId: 0
    property bool busy: false
    property string errorText: ""

    signal tripChosen(var trip)
    signal backRequested()

    function load() {
        root.busy = true
        root.errorText = ""
        root.trips = []
        root.requestId = gara.get("curse", { zi: Gara.dayParam(root.day), dest: root.destId })
    }

    function stateText(trip) {
        if (trip.stare === "C")
            return qsTr("Suspended")
        if (trip.stare === "P")
            return qsTr("Departed")
        if (trip.locuri_libere !== null && trip.locuri_libere <= 0)
            return qsTr("Full")
        return qsTr("Not for sale")
    }

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: root.destName
        onBackRequested: root.backRequested()
    }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            root.busy = false
            if (ok)
                root.trips = data.curse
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
            text: Gara.dayLabel(root.day)
            color: Theme.textSecondary
            font.pixelSize: 14 * Theme.fontScale
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: list

                anchors.fill: parent
                clip: true
                spacing: 8
                model: root.trips
                bottomMargin: 12 + safeArea.bottom

                delegate: Rectangle {
                    id: card

                    readonly property bool sellable: modelData.vandabila

                    width: list.width
                    implicitHeight: row.implicitHeight + 24
                    radius: 12
                    color: Theme.surface
                    border.color: Theme.border
                    opacity: card.sellable ? 1 : 0.55

                    RowLayout {
                        id: row

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        Label {
                            text: modelData.ora_plecare
                            font.pixelSize: 22 * Theme.fontScale
                            font.bold: true
                            color: Theme.textPrimary
                            Layout.alignment: Qt.AlignTop
                        }

                        ColumnLayout {
                            spacing: 3
                            Layout.fillWidth: true

                            Label {
                                text: Gara.routeName(modelData.denumire)
                                font.pixelSize: 15 * Theme.fontScale
                                font.bold: true
                                color: Theme.textPrimary
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            Label {
                                text: {
                                    var parts = []
                                    // ora_sosire (T1RUTA_M.D2) iese uneori înaintea plecării: nu se arată
                                    // până nu se lămurește ce înseamnă D2.
                                    if (modelData.distanta)
                                        parts.push(qsTr("%1 km").arg(modelData.distanta))
                                    parts.push(qsTr("trip %1").arg(modelData.codu))
                                    return parts.join(" · ")
                                }
                                font.pixelSize: 13 * Theme.fontScale
                                color: Theme.textSecondary
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            Label {
                                visible: modelData.pasaport
                                text: qsTr("Passport required")
                                font.pixelSize: 13 * Theme.fontScale
                                color: Theme.warning
                            }
                        }

                        ColumnLayout {
                            spacing: 3
                            Layout.alignment: Qt.AlignTop

                            Label {
                                text: Gara.money(modelData.pret)
                                font.pixelSize: 16 * Theme.fontScale
                                font.bold: true
                                color: Theme.textPrimary
                                Layout.alignment: Qt.AlignRight
                            }

                            Label {
                                text: card.sellable
                                      ? qsTr("%1 seats").arg(modelData.locuri_libere)
                                      : root.stateText(modelData)
                                font.pixelSize: 13 * Theme.fontScale
                                color: card.sellable ? Theme.success : Theme.danger
                                Layout.alignment: Qt.AlignRight
                            }
                        }
                    }

                    Components.TouchArea {
                        anchors.fill: parent
                        enabled: card.sellable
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
        }
    }
}
