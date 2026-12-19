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
// butonul lui de tipărire. Bonul fiscal se poate tipări doar aici, pe aparatul care l-a emis, și
// doar cât n-a ieșit (FiscalController îl mai ține); o copie a unui bon tipărit nu se face.
Page {
    id: root

    // HistoryData din lista de dinainte: detaliul se reface odată cu ea
    property var history
    property string opId: ""

    readonly property var item: root.history ? root.history.find(root.opId) : null
    readonly property bool fiscalLeft: root.item !== null && root.item.id > 0 && fiscal.hasPending
                                       && fiscal.pendingSaleId === root.item.id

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

    // bonul deja ieșit, tipărit din nou (/print_check, același număr): doar pe aparatul care l-a
    // emis, singurul care îi știe numărul. Iese identic, fără „COPIE” (vezi FiscalReprint).
    readonly property bool canReprintFiscal: root.item !== null && !root.fiscalLeft && !!root.item.fiscal
                                             && !!root.item.fiscal.document && root.item.fiscal.tiparit === true
    property string fiscalMessage: ""
    property bool fiscalFailed: false

    Connections {
        target: fiscalReprint

        function onFinished(documentNumber, ok, message) {
            root.fiscalFailed = !ok
            root.fiscalMessage = ok ? qsTr("Fiscal receipt %1 printed again.").arg(documentNumber)
                                    : qsTr("The fiscal receipt did not print: %1").arg(message)
        }
    }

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
                    readonly property color tone: root.item && root.item.kind === "failed" ? Theme.danger
                                                : root.item && root.item.kind === "problem" ? Theme.warning
                                                : Theme.textSecondary

                    visible: text !== ""
                    Layout.fillWidth: true
                    implicitHeight: notice.implicitHeight + 20
                    radius: 12
                    color: Theme.surface
                    border.color: tone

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

                // bonul fiscal rămas netipărit: doar pe acest aparat, cât FiscalController îl ține
                Components.PrimaryButton {
                    visible: root.fiscalLeft
                    text: qsTr("Print the fiscal receipt")
                    busy: fiscal.busy
                    Layout.fillWidth: true
                    onClicked: fiscal.retry()
                }

                Button {
                    id: copyButton

                    visible: root.canReprintFiscal
                    enabled: !fiscalReprint.busy && !fiscal.busy && !reprint.busy
                    text: fiscalReprint.busy ? qsTr("Printing…") : qsTr("Reprint the fiscal receipt")
                    font.pixelSize: 14 * Theme.fontScale
                    Layout.fillWidth: true
                    onClicked: {
                        root.fiscalMessage = ""
                        fiscalReprint.reprint(root.item.fiscal.document)
                    }

                    background: Rectangle {
                        implicitHeight: 44
                        radius: 12
                        color: "transparent"
                        border.color: Theme.border
                        opacity: copyButton.enabled ? (copyButton.pressed ? 0.7 : 1) : 0.45
                    }

                    contentItem: Label {
                        text: copyButton.text
                        font: copyButton.font
                        color: Theme.primary
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Label {
                    visible: root.canReprintFiscal && root.fiscalMessage !== ""
                    text: root.fiscalMessage
                    color: root.fiscalFailed ? Theme.danger : Theme.textSecondary
                    font.pixelSize: 13 * Theme.fontScale
                    wrapMode: Text.WordWrap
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
