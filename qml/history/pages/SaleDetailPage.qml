import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../../sale/Gara.js" as Gara
import "../components" as HistoryUi
import "../HistoryText.js" as HT
import ".." as HistoryData

// O vânzare din istoric: ce s-a întâmplat, cursa, plata, bonul fiscal și biletele, fiecare cu
// butonul lui de tipărire. Butoanele bonului fiscal sunt în components/FiscalActions.
Page {
    id: root

    // HistoryData din lista de dinainte: detaliul se reface odată cu ea
    property var history
    property string opId: ""

    readonly property var item: root.history ? root.history.find(root.opId) : null

    // cât se tipărește un bilet pagina nu se închide: serverul n-ar mai afla că a ieșit
    readonly property bool locked: reprint.busy

    signal backRequested()

    function infoRows() {
        var i = root.item
        if (!i)
            return []
        var rows = []
        var trip = [i.ora_cursa, Gara.placeName(i.dest || "")].filter(function (s) { return s }).join(" · ")
        if (trip !== "")
            rows.push([qsTr("Trip"), trip + (i.zi_cursa ? ", " + i.zi_cursa : "")])
        if ((i.locuri || []).length > 0)
            rows.push([qsTr("Seats"), i.locuri.join(", ")])
        var pay = HT.payText(i.pay_type) + " · " + Gara.money(i.suma)
        if (i.pay_type === 1 && i.primit > 0)
            pay += "\n" + qsTr("received %1, change %2").arg(Gara.money(i.primit)).arg(Gara.money(i.primit - i.suma))
        if (i.pay_type === 2 && i.rrn)
            pay += "\nRRN " + i.rrn
        rows.push([qsTr("Payment"), pay])
        if (i.fiscal)
            rows.push([qsTr("Fiscal receipt"), (i.fiscal.document ? i.fiscal.document + " · " : "")
                       + (i.fiscal.tiparit ? qsTr("printed") : qsTr("not printed"))])
        // codul întreg nu încape; începutul și sfârșitul ajung ca să fie găsit
        var op = String(i.op_id || "")
        rows.push([qsTr("Operation"), op.length > 16 ? op.slice(0, 8) + "…" + op.slice(-6) : op])
        return rows
    }

    background: Rectangle { color: Theme.background }

    HistoryData.TicketReprint {
        id: reprint

        onPrinted: root.history.load()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.bottomMargin: safeArea.bottom
        spacing: 0

        Components.PageHeader {
            title: root.item ? qsTr("Sale at %1").arg(root.item.ora) : qsTr("Sale")
            backEnabled: !root.locked
            Layout.fillWidth: true
            onBackRequested: root.backRequested()
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: content.height + 24
            clip: true

            ColumnLayout {
                id: content

                x: 16
                width: parent.width - 32
                spacing: 12

                // ce nu e în regulă
                Rectangle {
                    readonly property string text: root.item ? HT.explain(root.item) : ""
                    readonly property bool problem: root.item !== null && root.item.kind === "problem"
                    readonly property color tone: root.item && root.item.kind === "failed" ? Theme.danger
                                                : problem ? Theme.warning
                                                : Theme.textSecondary

                    visible: text !== ""
                    Layout.fillWidth: true
                    implicitHeight: notice.implicitHeight + 20
                    radius: 12
                    color: problem ? Theme.warningSurface : Theme.surface
                    border.color: problem ? Theme.warningLine : tone

                    Label {
                        id: notice

                        anchors.fill: parent
                        anchors.margins: 10
                        text: parent.text
                        color: parent.tone
                        wrapMode: Text.WordWrap
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: info.implicitHeight + 16
                    radius: 12
                    color: Theme.surface
                    border.color: Theme.border

                    GridLayout {
                        id: info

                        anchors.fill: parent
                        anchors.margins: 12
                        columns: 2
                        rowSpacing: 8
                        columnSpacing: 12

                        Repeater {
                            model: root.infoRows()

                            Label {
                                text: modelData[0]
                                font.pixelSize: 13 * Theme.fontScale
                                color: Theme.textSecondary
                                Layout.row: index
                                Layout.column: 0
                                Layout.alignment: Qt.AlignTop
                            }
                        }

                        Repeater {
                            model: root.infoRows()

                            Label {
                                text: modelData[1]
                                font.pixelSize: 13 * Theme.fontScale
                                color: Theme.textPrimary
                                wrapMode: Text.Wrap
                                horizontalAlignment: Text.AlignRight
                                Layout.row: index
                                Layout.column: 1
                                Layout.fillWidth: true
                            }
                        }
                    }
                }

                // bonul fiscal: de tipărit, de emis sau de retipărit (doar pe acest aparat)
                HistoryUi.FiscalActions {
                    item: root.item
                    ticketBusy: reprint.busy
                    Layout.fillWidth: true
                }

                Label {
                    visible: root.item !== null && (root.item.bilete || []).length > 0
                    text: qsTr("Tickets")
                    font.pixelSize: 15 * Theme.fontScale
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.topMargin: 4
                }

                Rectangle {
                    visible: root.item !== null && (root.item.bilete || []).length > 0
                    Layout.fillWidth: true
                    implicitHeight: tickets.implicitHeight
                    radius: 12
                    color: Theme.surface
                    border.color: Theme.border
                    clip: true

                    Column {
                        id: tickets

                        width: parent.width
                        topPadding: -1

                        Repeater {
                            model: root.item ? root.item.bilete || [] : []

                            HistoryUi.TicketPrintRow {
                                width: tickets.width
                                ticket: modelData
                                busy: reprint.code === modelData.cod
                                blocked: reprint.busy || !network.online
                                onPrintRequested: reprint.start(code)
                            }
                        }
                    }
                }

                // după retipărire lista n-a venit: biletele de sus sunt cele de dinainte
                Label {
                    visible: root.history !== null && root.history.error !== ""
                    text: root.history ? qsTr("The list was not refreshed: %1").arg(root.history.error) : ""
                    color: Theme.warning
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Label {
                    visible: reprint.error !== ""
                    text: reprint.error
                    color: Theme.danger
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }
    }
}
