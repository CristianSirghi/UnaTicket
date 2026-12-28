import QtQuick 2.15
import QtQuick.Layouts 1.15
import "../../../components/controls" as Components

// Butoanele paginii de card, după starea plății. Nicio stare n-are mai mult de două.
ColumnLayout {
    id: root

    // CardPage: retry(), leave(), order, unknown, selling
    property var page

    readonly property string cs: card.state

    spacing: 10

    // clientul n-a plătit încă: plata se oprește, rezultatul îl spune tot terminalul
    Components.PrimaryButton {
        visible: root.cs === "charging"
        text: qsTr("Cancel payment")
        secondary: true
        Layout.fillWidth: true
        onClicked: card.abort()
    }

    Components.PrimaryButton {
        visible: root.cs === "approved" && root.page.unknown
        text: qsTr("Check the sale")
        busy: root.page.selling
        Layout.fillWidth: true
        onClicked: root.page.order.checkSale()
    }

    // plata reluată după repornire nu e a biletelor de pe pagina de vânzare: nu se încearcă din nou
    Components.PrimaryButton {
        visible: root.cs === "failed" && !root.page.recover
        text: qsTr("Try again")
        busy: root.page.order.reaching
        Layout.fillWidth: true
        onClicked: root.page.retry()
    }

    Components.PrimaryButton {
        visible: root.cs === "cancelFailed"
        text: qsTr("Cancel the payment again")
        Layout.fillWidth: true
        onClicked: card.cancel("")
    }

    // anularea nu reușește deloc: banii rămân luați, casierul rezolvă cu administratorul
    Components.PrimaryButton {
        visible: root.cs === "cancelFailed"
        text: qsTr("Close without cancelling")
        secondary: true
        Layout.fillWidth: true
        onClicked: {
            card.forget()
            root.page.leave()
        }
    }

    Components.PrimaryButton {
        visible: root.cs === "failed" || root.cs === "cancelled"
        text: qsTr("Back to sale")
        secondary: root.cs === "failed" && !root.page.recover
        enabled: !root.page.locked
        Layout.fillWidth: true
        onClicked: root.page.leave()
    }
}
