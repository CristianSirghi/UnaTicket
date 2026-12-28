import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../../sale/components/notices" as SaleUi
import "../../sale/components/sheets" as SaleUi
import "../../sale/Gara.js" as Gara
import "../components" as HistoryUi
import "../History.js" as History
import ".." as HistoryData

// „Vânzările mele”: ce a vândut casierul pe acest aparat într-o zi (azi, ieri sau din calendar,
// până la 30 de zile), cu căutare (destinație, cod de bilet, bon fiscal, loc, sumă) și filtru după
// stare. Atingerea unei vânzări deschide detaliul.
Page {
    id: root

    property string filter: "all"
    readonly property alias sales: history

    // după căutare, apoi după stare
    readonly property var found: history.items.filter(function (i) {
        return History.matches(i, searchField.displayText, Gara.fold)
    })
    readonly property var shown: root.filter === "all"
                                 ? root.found
                                 : root.found.filter(function (i) { return i.kind === root.filter })
    readonly property int dayOffset: Gara.daysFromToday(history.day)

    signal backRequested()
    signal saleOpened(var history, string opId)

    Component.onCompleted: history.load()

    // la întoarcerea din detaliu (bilet retipărit), lista se reface
    StackView.onActivated: {
        if (history.serverRows !== null)
            history.load()
    }

    background: Rectangle { color: Theme.background }

    HistoryData.HistoryData { id: history }

    ColumnLayout {
        anchors.fill: parent
        anchors.bottomMargin: safeArea.bottom
        spacing: 0

        Components.PageHeader {
            title: qsTr("My sales")
            Layout.fillWidth: true
            onBackRequested: root.backRequested()
        }

        SaleUi.OfflineBanner {
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.bottomMargin: visible ? 8 : 0
        }

        Components.SearchField {
            id: searchField

            placeholderText: qsTr("Ticket code, receipt, destination")
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
        }

        // ziua: trei părți egale, pe toată lățimea
        RowLayout {
            spacing: 8
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 10

            HistoryUi.FilterChip {
                text: qsTr("Today")
                checked: root.dayOffset === 0
                Layout.fillWidth: true
                Layout.preferredWidth: Theme.fontScale > 1 ? implicitWidth : 1
                onClicked: history.setDay(Gara.today())
            }

            HistoryUi.FilterChip {
                text: qsTr("Yesterday")
                checked: root.dayOffset === -1
                Layout.fillWidth: true
                Layout.preferredWidth: Theme.fontScale > 1 ? implicitWidth : 1
                onClicked: history.setDay(Gara.addDays(Gara.today(), -1))
            }

            HistoryUi.FilterChip {
                text: root.dayOffset < -1 ? Qt.formatDate(history.day, "dd.MM.yyyy") : qsTr("Other day")
                checked: root.dayOffset < -1
                iconSource: "qrc:/icons/calendar.png"
                Layout.fillWidth: true
                Layout.preferredWidth: Theme.fontScale > 1 ? implicitWidth : 1
                onClicked: daySheet.open()
            }
        }

        // starea
        HistoryUi.KindTabs {
            current: root.filter
            tabs: [
                { kind: "all", label: qsTr("All"), count: History.count(root.found, "all") },
                { kind: "ok", label: qsTr("Done"), count: History.count(root.found, "ok") },
                { kind: "problem", label: qsTr("Incomplete"), count: History.count(root.found, "problem") },
                { kind: "failed", label: qsTr("Failed"), count: History.count(root.found, "failed") }
            ]
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 10
            onChosen: root.filter = kind
        }

        // fără server se văd doar cele de pe aparat
        Label {
            visible: history.error !== "" && network.online
            text: (history.serverRows === null ? qsTr("Only this device's records are shown: %1")
                                               : qsTr("The list was not refreshed: %1")).arg(history.error)
            font.pixelSize: 12 * Theme.fontScale
            color: Theme.warning
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 8
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 16
            radius: 16
            color: Theme.surface
            border.color: Theme.border
            clip: true

            ListView {
                id: list

                anchors.fill: parent
                anchors.topMargin: -1
                model: root.shown

                delegate: HistoryUi.HistoryRow {
                    width: list.width
                    item: modelData
                    onClicked: root.saleOpened(history, modelData.op_id)
                }
            }

            Components.LoadState {
                anchors.fill: parent
                busy: history.busy && history.items.length === 0
                empty: root.shown.length === 0 && !history.busy
                emptyText: history.items.length === 0 ? qsTr("No sales on this day.")
                         : root.found.length === 0 ? qsTr("Nothing found.")
                         : qsTr("No sales with this status.")
                onRetry: history.load()
            }

            // tras în jos: lista rămâne; dacă serverul nu răspunde, banda de sus spune de ce
            Components.PullRefresh {
                anchors.fill: parent
                target: list
                busy: history.busy && history.items.length > 0
                onRefresh: history.load()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.bottomMargin: 12

            Label {
                text: qsTr("Collected")
                font.pixelSize: 14 * Theme.fontScale
                color: Theme.textSecondary
                Layout.fillWidth: true
            }

            Label {
                text: Gara.money(History.collected(history.items))
                font.pixelSize: 16 * Theme.fontScale
                font.bold: true
                color: Theme.textPrimary
            }
        }
    }

    SaleUi.DaySheet {
        id: daySheet

        title: qsTr("Sales day")
        firstDay: -30
        lastDay: 0
        selected: history.day
        onChosen: history.setDay(day)
    }
}
