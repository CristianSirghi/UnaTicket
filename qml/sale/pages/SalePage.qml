import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components/buttons" as SaleUi
import "../components/card" as SaleUi
import "../components/headers" as SaleUi
import "../components/notices" as SaleUi
import "../components/sheets" as SaleUi
import "../components/tickets" as SaleUi
import ".." as SaleData
import "../Gara.js" as Gara
import "../Passengers.js" as Passengers

// Al patrulea pas: biletele alese, suma și încasarea. Fiecare loc e un rând; atingerea lui
// deschide reducerea și datele pasagerului (pe producție doar 0,1% din bilete au reducere).
// Cererile către server sunt în SaleOrder, regulile pentru locuri în Passengers.js; pagina doar
// le leagă. „Numerar” duce la pagina de încasare (CashPage), „Card” la pagina de card (CardPage);
// amândouă vând prin același SaleOrder.
Page {
    id: root

    property var day: Gara.today()
    property int destId: 0
    property string destName: ""
    property var trip: ({})
    property var seats: []

    // [{loc, inlesnire, certificat, nume, pasaport}], în ordinea locurilor
    property var passengers: []
    // grupul strâns, deschis de casier
    property bool expanded: false

    readonly property bool tripPassport: root.trip.pasaport === true
    readonly property string missing: Passengers.missing(root.passengers, order.discounts, root.tripPassport)
    readonly property bool editable: order.phase === "edit" && !order.reaching
    // cât se vinde, nu se știe dacă s-a vândut sau pornește plata cu cardul, nici butonul „Înapoi” al
    // terminalului nu iese
    readonly property bool locked: !root.editable

    signal backRequested()
    signal saleDone(var result)
    // Încasarea în numerar: pagina de încasare primește comanda și parametrii vânzării.
    signal cashRequested(var order, var params)
    // Plata cu cardul; recover = se reia plata rămasă de la o pornire anterioară.
    signal cardRequested(var order, var params, bool recover)
    signal reprintRequested(var ticket)
    // Cardul bonului fiscal: casierul alege cota TVA sau verifică serviciul.
    signal fiscalSettingsRequested()
    // Locul sau cursa nu mai sunt valabile: pagina de dinainte se reîncarcă.
    signal reloadRequested(string what, string message)

    function saleParams() {
        var list = root.passengers.filter(Passengers.hasData)
        var params = {
            zi: Gara.dayParam(root.day),
            codu: root.trip.codu,
            dest: root.destId,
            locuri: root.seats.join(",")
        }
        if (list.length > 0)
            params.pasageri = JSON.stringify(list)
        return params
    }

    function calculate() {
        order.calculate(root.saleParams(), root.missing)
    }

    function setPassenger(seat, p) {
        var copy = root.passengers.slice()
        copy[root.seats.indexOf(seat)] = p
        root.passengers = copy
        order.forget()
        root.calculate()
    }

    function payCash() {
        if (root.missing !== "") {
            order.saleError = root.missing
            return
        }
        order.saleError = ""
        paperDialog.check(function () { root.cashRequested(order, root.saleParams()) })
    }

    function payCard() {
        if (root.missing !== "") {
            order.saleError = root.missing
            return
        }
        order.saleError = ""
        paperDialog.check(function () {
            order.reach(function () { root.cardRequested(order, root.saleParams(), false) })
        })
    }

    Component.onCompleted: {
        root.passengers = root.seats.map(Passengers.empty)
        order.loadDiscounts(root.trip.codu)
        root.calculate()
    }

    // înapoi de la retipărire: cardul „bilet netipărit” dispare singur dacă biletul a ieșit
    StackView.onActivated: order.checkUnprinted()

    background: Rectangle { color: Theme.background }

    // fără hârtie nu se încasează: bonul și biletele n-ar ieși
    SaleUi.PaperDialog { id: paperDialog }

    SaleData.SaleOrder {
        id: order

        destName: root.destName
        tripTime: root.trip.ora_plecare || ""

        onSaleDone: root.saleDone(result)
        onReprintRequested: root.reprintRequested(ticket)
        onReloadRequested: root.reloadRequested(what, message)
        onRecalcNeeded: root.calculate()
    }

    SaleUi.PassengerSheet {
        id: sheet

        discounts: order.discounts
        discountsError: order.discountsError
        tripPassport: root.tripPassport
        onDiscountsRetry: order.loadDiscounts(order.discountsTrip)
        onApplied: function (seat, passenger) { root.setPassenger(seat, passenger) }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: safeArea.top + 12
        anchors.bottomMargin: 12 + safeArea.bottom
        spacing: 0

        SaleUi.TripHeader {
            trip: root.trip
            destName: root.destName
            day: root.day
            backEnabled: !root.locked
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            onBackRequested: root.backRequested()
        }

        // fără rețea nu se vinde; banda dispare singură când revine
        SaleUi.OfflineBanner {
            Layout.fillWidth: true
            Layout.topMargin: visible ? 10 : 0
            Layout.leftMargin: 16
            Layout.rightMargin: 16
        }

        Flickable {
            id: flick

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 12
            // Lățimea vine din Flickable; înălțimea din height (nu implicitHeight), ca să nu
            // apară binding loop cu etichetele WordWrap.
            contentWidth: width
            contentHeight: content.height + 12
            clip: true

            ColumnLayout {
                id: content

                x: 16
                width: flick.width - 32
                spacing: 10

                SaleUi.FiscalCard {
                    visible: !fiscal.ready
                    Layout.fillWidth: true
                    onSettingsRequested: root.fiscalSettingsRequested()
                }

                SaleUi.CardPendingCard {
                    visible: card.hasPending
                    // vânzarea reluată are nevoie de bon: cât altul e neterminat, așteaptă
                    enabled: fiscal.ready && root.editable
                    Layout.fillWidth: true
                    onResolveRequested: root.cardRequested(order, root.saleParams(), true)
                }

                SaleUi.UnprintedCard {
                    visible: order.unprintedCode !== ""
                    code: order.unprintedCode
                    Layout.fillWidth: true
                    onReprintRequested: order.reprintUnprinted()
                }

                SaleUi.TicketList {
                    passengers: root.passengers
                    discounts: order.discounts
                    tripPassport: root.tripPassport
                    expanded: root.expanded
                    seatSums: order.calcReady ? order.seatSums : null
                    enabled: root.editable
                    Layout.fillWidth: true
                    onSeatClicked: sheet.openFor(passenger.loc, passenger)
                    onGroupClicked: root.expanded = true
                }

                SaleUi.TotalBlock {
                    total: order.total
                    details: order.details
                    ready: order.calcReady
                    busy: order.calcBusy
                    error: order.calcError
                    canRetry: root.missing === ""
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    onRetryRequested: root.calculate()
                }
            }
        }

        // lângă butoane, nu în lista de deasupra: la multe bilete eroarea ar rămâne sub marginea ei
        Label {
            visible: order.saleError !== ""
            text: order.saleError
            color: order.phase === "unknown" ? Theme.warning : Theme.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 6
        }

        // Vânzarea trimisă fără răspuns: NU se vinde din nou, se întreabă serverul.
        Label {
            visible: order.phase === "unknown"
            text: qsTr("It is not known whether the sale was recorded. Do not sell again: check it first.")
            color: Theme.warning
            font.bold: true
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 6
        }

        // plata: Card și Numerar, egale; după o vânzare fără răspuns, doar verificarea
        RowLayout {
            visible: order.phase !== "unknown"
            spacing: 10
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 10

            SaleUi.PayButton {
                text: qsTr("Card")
                iconSource: "qrc:/icons/card_white.png"
                busy: order.phase === "selling" || order.reaching
                // doar pe terminalul SmartOne, cu bonul fiscal pregătit, fără o plată nelămurită și
                // cu rețea (serverul se mai întreabă o dată la apăsare)
                enabled: order.calcReady && !order.calcBusy && order.unprintedCode === "" && fiscal.ready
                         && card.available && !card.hasPending && !order.reaching && network.online
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                onClicked: root.payCard()
            }

            SaleUi.PayButton {
                text: qsTr("Cash")
                iconSource: "qrc:/icons/cash_white.png"
                busy: order.phase === "selling"
                // bonul fiscal se emite după COMMIT: fără terminal fiscal pregătit nu se vinde
                enabled: order.calcReady && !order.calcBusy && order.unprintedCode === "" && fiscal.ready
                         && !order.reaching && network.online
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                onClicked: root.payCash()
            }
        }

        Components.PrimaryButton {
            visible: order.phase === "unknown"
            text: qsTr("Check the sale")
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 10
            onClicked: order.checkSale()
        }
    }
}
