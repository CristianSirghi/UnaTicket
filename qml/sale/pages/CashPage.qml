import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components/cash" as SaleUi
import ".." as SaleData
import "../Cash.js" as Cash
import "../Gara.js" as Gara

// Încasarea în numerar, după pagina de vânzare: cât e de plată, calculatorul pentru suma primită,
// restul. „Plată exactă” doar scrie suma de plată, ca o bancnotă atinsă; de vândut vinde numai
// „Confirmă”. Vânzarea o face tot SaleOrder-ul paginii de vânzare: aici doar i se dă plata, iar
// răspunsul (gata, refuz, fără răspuns) vine prin semnalele lui, ca acolo.
Page {
    id: root

    property SaleData.SaleOrder order
    // parametrii vânzării (SalePage.saleParams), luați când s-a apăsat „Numerar”
    property var params: ({})
    property var trip: ({})
    property string destName: ""
    property int ticketCount: 0

    // ce scrie pe calculator; după o bancnotă atinsă, următoarea cifră începe o sumă nouă
    property string entry: ""
    property bool fresh: false

    readonly property real received: Cash.value(root.entry)
    readonly property bool selling: root.order !== null && root.order.phase === "selling"
    readonly property bool unknown: root.order !== null && root.order.phase === "unknown"
    // „Verifică vânzarea” apăsat: cât așteaptă răspunsul, rămâne singurul buton
    property bool checking: false
    readonly property bool mustCheck: root.unknown || (root.selling && root.checking)
    // cât serverul vinde sau nu se știe dacă a vândut, nici butonul „Înapoi” al terminalului nu
    // închide pagina: vânzarea ar rămâne în bază fără bon și bilete
    readonly property bool locked: root.selling || root.unknown

    signal backRequested()

    function press(key) {
        root.entry = Cash.press(root.fresh ? "" : root.entry, key)
        root.fresh = false
    }

    function backspace() {
        root.entry = root.fresh ? "" : Cash.backspace(root.entry)
        root.fresh = false
    }

    function choose(amount) {
        root.entry = Cash.textOf(amount)
        root.fresh = true
    }

    function sell() {
        root.checking = false
        root.order.sell(root.params, { type: "cash", received: root.received })
    }

    background: Rectangle { color: Theme.background }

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
                onClicked: root.backRequested()
            }

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true

                Label {
                    text: qsTr("Cash")
                    font.pixelSize: 19 * Theme.fontScale
                    font.bold: true
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: (root.trip.ora_plecare || "") + " · " + root.destName + " · "
                          + qsTr("%n ticket(s)", "", root.ticketCount)
                    font.pixelSize: 13 * Theme.fontScale
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        SaleUi.CashDisplay {
            total: root.order ? root.order.total : 0
            entry: root.entry
            Layout.fillWidth: true
            Layout.topMargin: 16
        }

        SaleUi.CashChips {
            amounts: Cash.quickAmounts(root.order ? root.order.total : 0, 4)
            selected: root.received
            enabled: !root.selling && !root.unknown
            Layout.fillWidth: true
            Layout.topMargin: 16
            onChosen: root.choose(amount)
        }

        Components.Keypad {
            enabled: !root.selling && !root.unknown
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 10
            onKeyPressed: root.press(key)
            onBackspacePressed: root.backspace()
            onCleared: {
                root.entry = ""
                root.fresh = false
            }
        }

        Label {
            visible: root.order !== null && root.order.saleError !== ""
            text: root.order ? root.order.saleError : ""
            color: root.unknown ? Theme.warning : Theme.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.topMargin: 10
        }

        // Vânzarea trimisă fără răspuns: NU se vinde din nou, se întreabă serverul.
        Label {
            visible: root.unknown
            text: qsTr("It is not known whether the sale was recorded. Do not sell again: check it first.")
            color: Theme.warning
            font.bold: true
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.topMargin: 4
        }

        RowLayout {
            visible: !root.mustCheck
            spacing: 10
            Layout.fillWidth: true
            Layout.topMargin: 10

            Components.PrimaryButton {
                text: qsTr("Exact amount")
                secondary: true
                enabled: !root.selling && root.order !== null && root.order.total > 0
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                onClicked: root.choose(root.order.total)
            }

            Components.PrimaryButton {
                text: qsTr("Confirm")
                busy: root.selling
                enabled: !root.selling && root.order !== null
                         && Cash.enough(root.received, root.order.total)
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                onClicked: root.sell()
            }
        }

        Components.PrimaryButton {
            visible: root.mustCheck
            text: qsTr("Check the sale")
            busy: root.selling
            Layout.fillWidth: true
            Layout.topMargin: 10
            onClicked: {
                root.checking = true
                root.order.checkSale()
            }
        }
    }
}
