import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components/notices" as SaleUi
import "../components/tickets" as SaleUi
import ".." as SaleData
import "../Gara.js" as Gara

// După vânzare: suma (restul sau plata cu cardul), bonul fiscal și biletele. Tipărirea e în
// SalePrinting; dacă ceva n-a ieșit (de obicei hârtia), un singur panou spune ce a rămas și reia.
Page {
    id: root

    // {id, suma, primit, rest, pay_type, bilete: [{cod, loc, suma, text}]}
    property var result: ({})
    property bool reprint: false
    // apare pe rândurile bonului fiscal
    property string destName: ""

    readonly property bool byCard: Number(root.result.pay_type) === 2
    // cât ies bonul și biletele pagina nu se închide, nici cu butonul „Înapoi” al terminalului
    readonly property bool locked: job.busy

    signal newSaleRequested()

    SaleData.SalePrinting {
        id: job
        result: root.result
        reprint: root.reprint
        destName: root.destName
    }

    // Săgeata din pagină și butonul terminalului: la o vânzare nouă, nu la locurile tocmai vândute.
    function goBack() {
        if (!job.busy)
            root.newSaleRequested()
    }

    Component.onCompleted: job.start()

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: root.reprint ? qsTr("Reprint") : qsTr("Sale complete")
        onBackRequested: root.goBack()
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 24 + safeArea.bottom
        clip: true

        ColumnLayout {
            id: col

            x: 16
            width: parent.width - 32
            spacing: 10

            // Restul: primul lucru pe care îl caută casierul (la card, suma luată de pe card).
            Rectangle {
                visible: !root.reprint
                Layout.fillWidth: true
                implicitHeight: 96
                radius: 14
                color: Theme.surface
                border.color: Theme.border

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.byCard ? qsTr("Paid by card") : qsTr("Change")
                        color: Theme.textSecondary
                    }

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Gara.money(root.byCard ? root.result.suma : root.result.rest)
                        font.pixelSize: 34 * Theme.fontScale
                        font.bold: true
                        color: Theme.success
                    }
                }
            }

            Label {
                visible: !root.reprint && !root.byCard
                text: qsTr("Paid %1, received %2").arg(Gara.money(root.result.suma)).arg(Gara.money(root.result.primit))
                color: Theme.textSecondary
                Layout.alignment: Qt.AlignHCenter
            }

            // Bonul fiscal și biletele, cât se tipăresc sau după ce au ieșit.
            RowLayout {
                visible: status.text !== ""
                Layout.fillWidth: true
                spacing: 8

                BusyIndicator {
                    visible: job.busy
                    running: job.busy
                    implicitWidth: 28
                    implicitHeight: 28
                }

                Label {
                    id: status

                    text: job.fiscalBusy
                          ? (fiscal.state === "printing" ? qsTr("Printing the fiscal receipt…")
                                                         : qsTr("Issuing the fiscal receipt…"))
                          : job.printing ? job.printStatus
                          : job.stuck ? ""
                          : [job.fiscalResult === "ok" ? qsTr("Fiscal receipt printed.") : "",
                             job.printStatus].filter(function (x) { return x !== "" }).join(" ")
                    color: Theme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Label {
                visible: job.fiscalResult === "skipped"
                text: qsTr("No fiscal receipt: this device is not a fiscal terminal.")
                color: Theme.warning
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            // bonul n-a ieșit și nu se poate relua din panoul de mai jos: se spune doar de ce
            Label {
                visible: job.fiscalResult === "failed" && !job.fiscalLeft && !job.busy
                text: job.fiscalError
                color: Theme.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            SaleUi.PrintTroublePanel {
                visible: job.stuck
                printing: job
                Layout.fillWidth: true
                onResumeRequested: job.resume()
            }

            Label {
                visible: job.serverError !== ""
                text: qsTr("The server did not record the printing: %1").arg(job.serverError)
                color: Theme.warning
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Components.PrimaryButton {
                text: root.reprint ? qsTr("Back to sale") : qsTr("New sale")
                enabled: !job.busy
                secondary: job.stuck
                Layout.fillWidth: true
                onClicked: root.newSaleRequested()
            }

            // Textul biletelor, cum iese pe hârtie.
            Repeater {
                model: job.tickets

                delegate: SaleUi.TicketPreview {
                    ticketText: modelData.text
                    availableWidth: col.width
                    Layout.fillWidth: true
                }
            }
        }
    }
}
