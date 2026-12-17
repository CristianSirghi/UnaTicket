import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../Gara.js" as Gara

// Biletele alese: reducerea pe fiecare loc, suma exactă (calculată de server, fără să
// rămână ceva în bază) și încasarea cu numerar. Vânzarea se scrie abia la „Încasează”.
Page {
    id: root

    property var day: Gara.today()
    property int destId: 0
    property string destName: ""
    property var trip: ({})
    property var seats: []

    // [{loc, inlesnire, certificat, nume, pasaport}], în ordinea locurilor
    property var passengers: []
    property var discounts: []

    property real total: 0
    property var details: ({})
    property bool calcReady: false
    property bool calcBusy: false
    property string calcError: ""

    // edit | selling | unknown (vânzarea trimisă fără răspuns)
    property string phase: "edit"
    property string saleError: ""
    property string opId: ""
    property string unprintedCode: ""

    property int discountsReq: 0
    property int calcReq: 0
    property int saleReq: 0
    property int opReq: 0
    property int unprintedReq: 0

    signal backRequested()
    signal saleDone(var result)
    signal reprintRequested(var ticket)
    // Locul sau cursa nu mai sunt valabile: pagina de dinainte se reîncarcă.
    signal reloadRequested(string what)

    readonly property real received: {
        var v = parseFloat(String(receivedField.text).replace(",", "."))
        return isNaN(v) ? 0 : v
    }
    readonly property real change: Math.round((root.received - root.total) * 100) / 100

    function discountFor(code) {
        for (var i = 0; i < root.discounts.length; ++i)
            if (root.discounts[i].cod === code)
                return root.discounts[i]
        return null
    }

    function needsPassport(d) {
        return root.trip.pasaport === true || (d !== null && d.cere_pasaport === true)
    }

    // Ce lipsește ca să se poată vinde; "" = nimic. Aceleași reguli ca triggerul bazei.
    function missingData() {
        for (var i = 0; i < root.passengers.length; ++i) {
            var p = root.passengers[i]
            var d = root.discountFor(p.inlesnire)
            var doc = p.certificat.trim()
            if (d && d.cere_legitimatie && doc === "")
                return qsTr("Seat %1: enter the discount document number.").arg(p.loc)
            if (d && doc !== "" && (doc.length < d.legitimatie_min || doc.length > d.legitimatie_max))
                return qsTr("Seat %1: the document number must have %2 to %3 characters.")
                       .arg(p.loc).arg(d.legitimatie_min).arg(d.legitimatie_max)
            if ((d && d.cere_nume || root.trip.pasaport) && p.nume.trim() === "")
                return qsTr("Seat %1: enter the passenger's name.").arg(p.loc)
            if (d && d.pasaport_tip && ["C", "N"].indexOf(p.pasaport.trim().toUpperCase()) < 0)
                return qsTr("Seat %1: enter C (upholstered) or N (not upholstered) in the passport field.").arg(p.loc)
            if (root.needsPassport(d) && p.pasaport.trim() === "")
                return qsTr("Seat %1: enter the passport number.").arg(p.loc)
        }
        return ""
    }

    function saleParams() {
        var list = []
        for (var i = 0; i < root.passengers.length; ++i) {
            var p = root.passengers[i]
            if (p.inlesnire !== "" || p.certificat !== "" || p.nume !== "" || p.pasaport !== "")
                list.push(p)
        }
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

    function setPassenger(index, field, value) {
        var copy = root.passengers.slice()
        var p = Object.assign({}, copy[index])
        p[field] = value
        copy[index] = p
        root.passengers = copy
        // altă vânzare: id nou, ca serverul să n-o confunde cu cea refuzată
        root.opId = ""
        root.calcReady = false
        calcTimer.restart()
    }

    function calculate() {
        calcTimer.stop()
        var missing = root.missingData()
        if (missing !== "") {
            // baza ar refuza oricum: nu trimitem până nu sunt toate datele
            root.calcReady = false
            root.calcError = missing
            return
        }
        root.calcBusy = true
        root.calcError = ""
        root.calcReq = gara.post("vanzare_calcul", root.saleParams())
    }

    function sell() {
        var missing = root.missingData()
        if (missing !== "") {
            root.saleError = missing
            return
        }
        if (root.received < root.total - 0.04) {
            root.saleError = qsTr("The amount received is less than the amount to pay.")
            return
        }
        if (root.opId === "")
            root.opId = gara.newOpId()
        var params = root.saleParams()
        params.op_id = root.opId
        params.pay_type = 1
        params.suma = root.total.toFixed(1)
        params.primit = root.received.toFixed(1)
        root.saleError = ""
        root.phase = "selling"
        root.saleReq = gara.post("vanzare", params)
    }

    function checkSale() {
        root.phase = "selling"
        root.saleError = ""
        root.opReq = gara.get("operatie", { op_id: root.opId })
    }

    function handleSaleRefused(data, message) {
        root.phase = "edit"
        root.saleError = message
        if (data && data.netiparit)
            root.unprintedCode = data.netiparit
        if (data && data.reincarca)
            root.reloadRequested(data.reincarca)
        else if (data && data.suma_noua !== undefined)
            root.calculate()
    }

    Component.onCompleted: {
        var list = []
        for (var i = 0; i < root.seats.length; ++i)
            list.push({ loc: root.seats[i], inlesnire: "", certificat: "", nume: "", pasaport: "" })
        root.passengers = list
        root.discountsReq = gara.get("inlesniri", { codu: root.trip.codu })
        root.calculate()
    }

    Timer {
        id: calcTimer

        interval: 700
        onTriggered: root.calculate()
    }

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: qsTr("Tickets")
        onBackRequested: {
            if (root.phase !== "selling")
                root.backRequested()
        }
    }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId === root.discountsReq) {
                if (ok)
                    root.discounts = data.inlesniri
                return
            }
            if (requestId === root.calcReq) {
                root.calcBusy = false
                if (ok) {
                    root.total = data.suma
                    root.details = data.detalii
                    root.calcReady = true
                } else {
                    root.calcReady = false
                    root.calcError = message
                    if (data && data.netiparit)
                        root.unprintedCode = data.netiparit
                    if (data && data.reincarca)
                        root.reloadRequested(data.reincarca)
                }
                return
            }
            if (requestId === root.saleReq) {
                if (ok) {
                    root.phase = "edit"
                    root.saleDone(data)
                } else if (data && data.fara_raspuns) {
                    root.phase = "unknown"
                    root.saleError = message
                } else {
                    root.handleSaleRefused(data, message)
                }
                return
            }
            if (requestId === root.opReq) {
                if (!ok) {
                    root.phase = "unknown"
                    root.saleError = message
                } else if (data.stare === "gata") {
                    root.phase = "edit"
                    root.saleDone(data)
                } else if (data.stare === "inceput") {
                    root.phase = "unknown"
                    root.saleError = qsTr("The server is still processing the sale. Check again in a few seconds.")
                } else {
                    // nu a ajuns în bază: se poate încerca din nou, cu alt id
                    root.opId = ""
                    root.phase = "edit"
                    root.saleError = data.mesaj ? data.mesaj : qsTr("The sale was not recorded. You can try again.")
                }
                return
            }
            if (requestId === root.unprintedReq) {
                if (ok && data.bilet)
                    root.reprintRequested(data.bilet)
                else if (ok)
                    root.unprintedCode = ""
                else
                    root.saleError = message
            }
        }
    }

    Flickable {
        id: flick

        anchors.fill: parent
        // Lățimea vine din Flickable, nu din contentItem. Înălțimea se ia din height, nu din
        // implicitHeight: citit în timpul legării, implicitHeight-ul unui ColumnLayout cu
        // etichete WordWrap se recalculează pe loc și dă binding loop pe contentHeight.
        contentWidth: width
        contentHeight: content.height + 24 + safeArea.bottom
        clip: true
        interactive: root.phase === "edit"

        ColumnLayout {
            id: content

            x: 16
            width: flick.width - 32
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
                text: Gara.dayLabel(root.day) + " → " + root.destName
                font.pixelSize: 13 * Theme.fontScale
                color: Theme.textSecondary
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            // Bilet netipărit al casierului: baza nu lasă alte vânzări până nu se rezolvă.
            Rectangle {
                visible: root.unprintedCode !== ""
                Layout.fillWidth: true
                implicitHeight: unprintedCol.implicitHeight + 24
                radius: 12
                color: Theme.surface
                border.color: Theme.warning

                ColumnLayout {
                    id: unprintedCol

                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Label {
                        text: qsTr("Ticket %1 was sold but not printed. Reprint it before selling again.")
                              .arg(root.unprintedCode)
                        color: Theme.warning
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    Components.PrimaryButton {
                        text: qsTr("Reprint ticket")
                        Layout.fillWidth: true
                        onClicked: root.unprintedReq = gara.get("netiparit")
                    }
                }
            }

            // Modelul e lista locurilor, care nu se schimbă: altfel fiecare literă tastată
            // ar recrea câmpurile și le-ar lua focusul.
            Repeater {
                model: root.seats

                delegate: Rectangle {
                    id: card

                    readonly property int pIndex: index
                    readonly property var passenger: root.passengers[card.pIndex] || ({})
                    readonly property var discount: root.discountFor(card.passenger.inlesnire)
                    readonly property bool needsDoc: card.discount !== null && card.discount.cere_legitimatie
                    readonly property bool needsName: (card.discount !== null && card.discount.cere_nume)
                                                      || root.trip.pasaport === true
                    readonly property bool needsPass: root.needsPassport(card.discount)
                    readonly property bool passType: card.discount !== null && card.discount.pasaport_tip === true

                    Layout.fillWidth: true
                    implicitHeight: cardCol.implicitHeight + 24
                    radius: 12
                    color: Theme.surface
                    border.color: Theme.border

                    ColumnLayout {
                        id: cardCol

                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        Label {
                            text: qsTr("Seat %1").arg(modelData)
                            font.pixelSize: 16 * Theme.fontScale
                            font.bold: true
                            color: Theme.textPrimary
                        }

                        ComboBox {
                            Layout.fillWidth: true
                            enabled: root.phase === "edit"
                            // stilul implicit e deschis la culoare; îl aducem la tema aplicației
                            palette.button: Theme.background
                            palette.buttonText: Theme.textPrimary
                            palette.base: Theme.surface
                            palette.window: Theme.surface
                            palette.windowText: Theme.textPrimary
                            palette.text: Theme.textPrimary
                            palette.highlight: Theme.primary
                            palette.highlightedText: "white"
                            palette.light: Theme.border
                            palette.mid: Theme.border
                            palette.dark: Theme.border

                            delegate: ItemDelegate {
                                width: parent ? parent.width : 0
                                highlighted: ListView.isCurrentItem

                                contentItem: Label {
                                    text: modelData.denumire
                                    color: Theme.textPrimary
                                    elide: Text.ElideRight
                                    verticalAlignment: Text.AlignVCenter
                                }

                                background: Rectangle {
                                    color: parent.highlighted || parent.down ? Theme.border : Theme.surface
                                }
                            }
                            textRole: "denumire"
                            model: [{ cod: "", denumire: qsTr("No discount") }].concat(root.discounts)
                            onActivated: function (i) {
                                root.setPassenger(card.pIndex, "inlesnire", i === 0 ? "" : root.discounts[i - 1].cod)
                            }
                        }

                        Components.FormField {
                            visible: card.needsDoc
                            Layout.fillWidth: true
                            placeholderText: qsTr("Discount document number")
                            enabled: root.phase === "edit"
                            onTextEdited: root.setPassenger(card.pIndex, "certificat", text)
                        }

                        Components.FormField {
                            visible: card.needsName
                            Layout.fillWidth: true
                            placeholderText: qsTr("Passenger name")
                            enabled: root.phase === "edit"
                            onTextEdited: root.setPassenger(card.pIndex, "nume", text)
                        }

                        Components.FormField {
                            visible: card.needsPass || card.passType
                            Layout.fillWidth: true
                            placeholderText: card.passType ? qsTr("C (upholstered) or N (not upholstered)")
                                                           : qsTr("Passport number")
                            enabled: root.phase === "edit"
                            onTextEdited: root.setPassenger(card.pIndex, "pasaport", text)
                        }
                    }
                }
            }

            // Suma de plată, de la server
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: totalCol.implicitHeight + 24
                radius: 12
                color: Theme.surface
                border.color: Theme.border

                ColumnLayout {
                    id: totalCol

                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true

                        Label {
                            text: qsTr("To pay")
                            font.pixelSize: 16 * Theme.fontScale
                            color: Theme.textPrimary
                            Layout.fillWidth: true
                        }

                        BusyIndicator {
                            visible: root.calcBusy
                            running: root.calcBusy
                            implicitWidth: 28
                            implicitHeight: 28
                        }

                        Label {
                            visible: !root.calcBusy
                            text: root.calcReady ? Gara.money(root.total) : "—"
                            font.pixelSize: 24 * Theme.fontScale
                            font.bold: true
                            color: Theme.textPrimary
                        }
                    }

                    Repeater {
                        model: {
                            if (!root.calcReady)
                                return []
                            var order = ["tarif", "bagaj", "rezervare_loc", "bronare", "comision", "reducere"]
                            return Object.keys(root.details).sort(function (a, b) {
                                var ia = order.indexOf(a), ib = order.indexOf(b)
                                return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib)
                            })
                        }

                        delegate: RowLayout {
                            Layout.fillWidth: true

                            Label {
                                text: ({
                                    tarif: qsTr("Fare"),
                                    comision: qsTr("Advance sale fee"),
                                    bagaj: qsTr("Luggage"),
                                    reducere: qsTr("Discount"),
                                    rezervare_loc: qsTr("Seat reservation"),
                                    bronare: qsTr("Booking")
                                })[modelData] || modelData
                                font.pixelSize: 13 * Theme.fontScale
                                color: Theme.textSecondary
                                Layout.fillWidth: true
                            }

                            Label {
                                text: Gara.money(root.details[modelData])
                                font.pixelSize: 13 * Theme.fontScale
                                color: Theme.textSecondary
                            }
                        }
                    }

                    Label {
                        visible: root.calcError !== ""
                        text: root.calcError
                        color: Theme.danger
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    Components.PrimaryButton {
                        visible: root.calcError !== "" && !root.calcBusy && root.missingData() === ""
                        text: qsTr("Calculate again")
                        secondary: true
                        Layout.fillWidth: true
                        onClicked: root.calculate()
                    }
                }
            }

            // Numerar
            Label {
                text: qsTr("Cash received")
                color: Theme.textSecondary
                Layout.topMargin: 4
            }

            Components.FormField {
                id: receivedField

                Layout.fillWidth: true
                enabled: root.phase === "edit"
                inputMethodHints: Qt.ImhFormattedNumbersOnly
                validator: RegularExpressionValidator { regularExpression: /^\d{0,6}([.,]\d{0,2})?$/ }
                placeholderText: root.calcReady ? root.total.toFixed(2) : ""
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [0, 50, 100, 200, 500]

                    delegate: Components.PrimaryButton {
                        width: 72
                        implicitHeight: 42
                        secondary: true
                        enabled: root.phase === "edit" && root.calcReady
                                 && (modelData === 0 || modelData >= root.total)
                        text: modelData === 0 ? qsTr("Exact") : String(modelData)
                        onClicked: receivedField.text = modelData === 0 ? root.total.toFixed(2) : String(modelData)
                    }
                }
            }

            RowLayout {
                visible: root.calcReady && receivedField.text !== ""
                Layout.fillWidth: true

                Label {
                    text: qsTr("Change")
                    font.pixelSize: 16 * Theme.fontScale
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                }

                Label {
                    text: root.change >= 0 ? Gara.money(root.change) : qsTr("not enough")
                    font.pixelSize: 22 * Theme.fontScale
                    font.bold: true
                    color: root.change >= 0 ? Theme.success : Theme.danger
                }
            }

            Label {
                visible: root.saleError !== ""
                text: root.saleError
                color: root.phase === "unknown" ? Theme.warning : Theme.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            // Vânzarea trimisă fără răspuns: NU se vinde din nou, se întreabă serverul.
            Label {
                visible: root.phase === "unknown"
                text: qsTr("It is not known whether the sale was recorded. Do not sell again: check it first.")
                color: Theme.warning
                font.bold: true
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Components.PrimaryButton {
                visible: root.phase === "unknown"
                text: qsTr("Check the sale")
                Layout.fillWidth: true
                onClicked: root.checkSale()
            }

            Components.PrimaryButton {
                visible: root.phase !== "unknown"
                text: root.calcReady ? qsTr("Take %1 and print").arg(Gara.money(root.total))
                                     : qsTr("Take cash and print")
                busy: root.phase === "selling"
                enabled: root.calcReady && !root.calcBusy && root.unprintedCode === ""
                         && receivedField.text !== "" && root.change >= 0
                Layout.fillWidth: true
                Layout.topMargin: 4
                onClicked: root.sell()
            }
        }
    }
}
