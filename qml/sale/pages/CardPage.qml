import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components/card" as SaleUi
import "../components/notices" as SaleUi
import ".." as SaleData
import "../Gara.js" as Gara

// Plata cu cardul, după pagina de vânzare (ghid Gara 6.1). Ecranul cu cardul și PIN-ul e al
// aplicației SmartOne de pe terminal; aici casierul vede pașii și ce s-a întâmplat:
// terminalul ia banii (`card`), apoi vânzarea se înregistrează prin SaleOrder-ul paginii de
// vânzare. Dacă serverul refuză vânzarea după ce banii au fost luați, refuzul se verifică o
// dată (poate vânzarea a ajuns totuși în bază) și abia apoi plata se anulează pe terminal.
// Cererea „vanzare” se salvează odată cu plata (card.sale), deci cu `recover` (o plată rămasă
// de la o pornire anterioară) vânzarea se termină la fel: aceeași cerere, același op_id, iar
// serverul răspunde cu vânzarea dacă o făcuse deja. Doar o plată din versiunile fără cererea
// salvată se caută după id; negăsită, se anulează.
Page {
    id: root

    property SaleData.SaleOrder order
    property var params: ({})
    property var trip: ({})
    property string destName: ""
    property int ticketCount: 0
    property bool recover: false

    // refuzul serverului se verifică o dată, cu „operatie”, înainte de anulare
    property bool verifying: false
    property string refusal: ""
    property bool saleSent: false

    readonly property string cs: card.state
    readonly property bool selling: root.order !== null && root.order.phase === "selling"
    readonly property bool unknown: root.order !== null && root.order.phase === "unknown"
    // cât timp banii pot fi luați fără vânzare, pagina nu se închide (nici cu butonul terminalului)
    readonly property bool locked: ["charging", "approved", "cancelling", "cancelFailed"].indexOf(root.cs) >= 0
    readonly property real amount: card.hasPending ? card.amount : (root.order ? root.order.total : 0)

    signal backRequested()

    function begin() {
        root.verifying = false
        root.refusal = ""
        root.saleSent = false
        root.order.saleError = ""
        root.order.newOperation()
        var body = root.order.saleBody(root.params, { type: "card", received: root.order.total })
        if (body)
            card.start(body.op_id, root.order.total, root.destName, body)
    }

    // „Încearcă din nou”: hârtia și serverul se verifică iar, ca la prima plată (pagina de vânzare)
    function retry() {
        paperDialog.check(function () { root.order.reach(root.begin) })
    }

    function approved() {
        if (root.saleSent)
            return
        root.saleSent = true
        var saved = card.sale
        if (!saved || !saved.op_id) {
            root.order.resume(card.payId)
            root.order.checkSale()
            return
        }
        var body = Object.assign({}, saved)
        body.rrn = card.rrn
        body.auth = card.authCode
        root.order.send(body)
    }

    function leave() {
        card.dismiss()
        if (!root.order.releaseReload())
            root.backRequested()
    }

    // butonul „Înapoi” al terminalului (main.qml): ca săgeata din pagină
    function goBack() {
        root.leave()
    }

    Component.onCompleted: {
        root.order.holdReload = true
        if (!root.recover) {
            root.begin()
            return
        }
        // fără cererea salvată se poate doar căuta vânzarea: „negăsită” e deja refuzul verificat
        if (!card.sale || !card.sale.op_id) {
            root.verifying = true
            root.refusal = qsTr("the sale was not confirmed before the app closed")
        }
        if (root.cs === "approved")
            root.approved()
    }

    Connections {
        target: card

        function onStateChanged() {
            // jurnalul local: plata cu cardul nu ajunge la server dacă nu trece
            var notes = {
                approved: { card: "aprobat", rrn: card.rrn || "" },
                failed: { card: "refuzat", stare: "esuat", mesaj: card.message },
                cancelled: { card: "anulat", mesaj: card.message },
                cancelFailed: { card: "neanulat", mesaj: card.message }
            }
            if (notes[card.state] && card.payId !== "")
                saleLog.note(card.payId, notes[card.state])
            if (card.state === "approved")
                root.approved()
        }
    }

    Connections {
        target: root.order

        function onSaleRefused(message) {
            if (card.state !== "approved")
                return
            if (!root.verifying) {
                root.verifying = true
                root.refusal = message
                root.order.checkSale()
                return
            }
            card.cancel(root.refusal !== "" ? root.refusal : message)
        }
    }

    background: Rectangle { color: Theme.background }

    SaleUi.PaperDialog { id: paperDialog }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: safeArea.top + 12
        anchors.bottomMargin: 12 + safeArea.bottom
        spacing: 0

        RowLayout {
            spacing: 12
            Layout.fillWidth: true

            Components.BackButton {
                color: Theme.textPrimary
                enabled: !root.locked
                onClicked: root.leave()
            }

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true

                Label {
                    text: qsTr("Card")
                    font.pixelSize: 19 * Theme.fontScale
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: root.recover ? card.label
                                       : (root.trip.ora_plecare || "") + " · " + root.destName + " · "
                                         + qsTr("%n ticket(s)", "", root.ticketCount)
                    font.pixelSize: 13 * Theme.fontScale
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        Label {
            text: qsTr("Amount to pay")
            color: Theme.textSecondary
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 28
        }

        Label {
            text: Gara.money(root.amount)
            font.pixelSize: 36 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            Layout.alignment: Qt.AlignHCenter
        }

        Label {
            visible: card.cardNumber !== ""
            text: qsTr("Card **** %1").arg(card.cardNumber.slice(-4))
            color: Theme.textSecondary
            Layout.alignment: Qt.AlignHCenter
        }

        SaleUi.CardSteps {
            current: root.cs === "charging" || root.cs === "failed" ? 0 : (root.cs === "idle" ? 2 : 1)
            failed: ["failed", "cancelling", "cancelled", "cancelFailed"].indexOf(root.cs) >= 0
            Layout.fillWidth: true
            Layout.topMargin: 28
        }

        Item { Layout.fillHeight: true }

        SaleUi.CardNotice {
            page: root
            Layout.fillWidth: true
            Layout.bottomMargin: 12
        }

        SaleUi.CardActions {
            page: root
            Layout.fillWidth: true
        }
    }
}
