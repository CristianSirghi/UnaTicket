import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components
import "../../Passengers.js" as Passengers

// Datele unui loc: reducerea și, doar când trebuie, legitimația, numele și pașaportul.
// Urcă de jos; cât se scrie într-un câmp stă sus, ca să nu fie acoperită de tastatură.
Popup {
    id: root

    property int seat: 0
    property var discounts: []
    // reducerile n-au venit de la server: se spune și se pot cere din nou
    property string discountsError: ""
    property bool tripPassport: false

    property string code: ""
    property string error: ""

    signal applied(int seat, var passenger)
    signal discountsRetry()

    readonly property var discount: Passengers.discountFor(root.discounts, root.code)
    readonly property bool needsDoc: root.discount !== null && root.discount.cere_legitimatie
    readonly property bool needsName: (root.discount !== null && root.discount.cere_nume) || root.tripPassport
    readonly property bool passType: root.discount !== null && root.discount.pasaport_tip === true
    readonly property bool needsPassport: root.tripPassport
                                          || (root.discount !== null && root.discount.cere_pasaport === true)
    // Sus din clipa în care un câmp primește focus, nu când apare tastatura: altfel Android împinge
    // fereastra în sus (câmpul era sub tastatură) și apoi o urcăm și noi, iar capul panoului iese
    // din ecran.
    readonly property bool editing: docField.activeFocus || nameField.activeFocus || passField.activeFocus
                                    || Qt.inputMethod.visible

    // Un câmp ascuns nu trebuie să rămână cu focus: tastatura ar rămâne deschisă, iar Android ar
    // împinge fereastra în sus după un câmp care nu se mai vede (capul panoului iese din ecran).
    function dropFocus() {
        Qt.inputMethod.hide()
        column.forceActiveFocus()
    }

    // Enter pe tastatură: următorul câmp vizibil, iar după ultimul, „Gata”
    function nextAfter(field) {
        var order = [docField, nameField, passField]
        for (var i = order.indexOf(field) + 1; i < order.length; ++i) {
            if (order[i].visible) {
                order[i].forceActiveFocus()
                return
            }
        }
        root.apply()
    }

    function openFor(seat, p) {
        root.dropFocus()
        root.seat = seat
        root.code = p.inlesnire || ""
        docField.text = p.certificat || ""
        nameField.text = p.nume || ""
        passField.text = p.pasaport || ""
        root.error = ""
        root.open()
    }

    function apply() {
        // câmpurile ascunse nu se trimit: altfel ar rămâne date de la o reducere schimbată
        var p = {
            loc: root.seat,
            inlesnire: root.code,
            certificat: root.needsDoc ? docField.text.trim() : "",
            nume: root.needsName ? nameField.text.trim() : "",
            pasaport: root.passType ? Passengers.passportType(passField.text)
                                    : root.needsPassport ? passField.text.trim() : ""
        }
        var problem = Passengers.problem(p, root.discounts, root.tripPassport)
        if (problem !== "") {
            root.error = problem
            return
        }
        Qt.inputMethod.hide()
        root.applied(root.seat, p)
        root.close()
    }

    parent: Overlay.overlay
    modal: true
    focus: true
    padding: 0
    width: parent ? parent.width : 360
    height: column.implicitHeight + 16 + safeArea.bottom
    y: root.editing ? safeArea.top + 8 : (parent ? parent.height - height : 0)
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle { color: "#66000000" }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 150 }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 120 }
    }

    background: Rectangle {
        color: Theme.surface
        radius: 20

        // jos, colțurile drepte: panoul stă lipit de marginea ecranului
        Rectangle {
            visible: !root.editing
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.radius
            color: parent.color
        }
    }

    ColumnLayout {
        id: column

        width: root.availableWidth
        spacing: 0

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            Layout.preferredWidth: 36
            Layout.preferredHeight: 4
            radius: 2
            color: Theme.border
        }

        Label {
            text: qsTr("Seat %1").arg(root.seat)
            font.pixelSize: 17 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            Layout.leftMargin: 20
            Layout.topMargin: 14
        }

        Label {
            text: qsTr("Discount")
            font.pixelSize: 13 * Theme.fontScale
            color: Theme.textSecondary
            Layout.leftMargin: 20
            Layout.topMargin: 12
        }

        Flow {
            spacing: 8
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 8

            Repeater {
                model: [{ cod: "", denumire: qsTr("No discount") }].concat(root.discounts)

                delegate: Rectangle {
                    readonly property bool on: modelData.cod === root.code

                    width: Math.min(chipLabel.implicitWidth + 28, column.width - 40)
                    height: 42
                    radius: 21
                    color: on ? Theme.primary : Theme.surface
                    border.color: on ? Theme.primary : Theme.border

                    Label {
                        id: chipLabel

                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 28)
                        elide: Text.ElideRight
                        text: Passengers.discountName(modelData)
                        font.pixelSize: 15 * Theme.fontScale
                        font.bold: parent.on
                        color: parent.on ? "white" : Theme.textPrimary
                    }

                    Components.TouchArea {
                        anchors.fill: parent
                        onClicked: {
                            // se alege reducerea, nu se scrie: tastatura se închide
                            root.dropFocus()
                            root.code = modelData.cod
                            root.error = ""
                        }
                    }
                }
            }
        }

        RowLayout {
            visible: root.discountsError !== ""
            spacing: 10
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 10

            Label {
                text: qsTr("The discounts did not load: %1").arg(root.discountsError)
                color: Theme.danger
                font.pixelSize: 14 * Theme.fontScale
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Components.PrimaryButton {
                text: qsTr("Reload")
                secondary: true
                implicitHeight: 42
                Layout.preferredWidth: 110 * Theme.fontScale
                onClicked: root.discountsRetry()
            }
        }

        Components.FormField {
            id: docField

            visible: root.needsDoc
            placeholderText: qsTr("Discount document number")
            inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            onAccepted: root.nextAfter(docField)
            onVisibleChanged: if (!visible && activeFocus) root.dropFocus()
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 14
        }

        Components.FormField {
            id: nameField

            visible: root.needsName
            placeholderText: qsTr("Passenger name")
            inputMethodHints: Qt.ImhNoPredictiveText
            onAccepted: root.nextAfter(nameField)
            onVisibleChanged: if (!visible && activeFocus) root.dropFocus()
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 10
        }

        Components.FormField {
            id: passField

            visible: root.needsPassport || root.passType
            placeholderText: root.passType ? qsTr("C (upholstered) or N (not upholstered)")
                                           : qsTr("Passport number")
            inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            onAccepted: root.nextAfter(passField)
            onVisibleChanged: if (!visible && activeFocus) root.dropFocus()
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 10
        }

        Label {
            visible: root.error !== ""
            text: root.error
            color: Theme.danger
            font.pixelSize: 14 * Theme.fontScale
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 10
        }

        Components.PrimaryButton {
            text: qsTr("Done")
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 16
            onClicked: root.apply()
        }
    }
}
