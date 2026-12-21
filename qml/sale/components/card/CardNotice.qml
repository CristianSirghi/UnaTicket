import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"

// Ce se întâmplă acum cu plata cu cardul, pe înțelesul casierului (pagina de card).
Rectangle {
    id: root

    // CardPage: faza vânzării (unknown) și mesajul serverului
    property var page

    readonly property string cs: card.state
    readonly property bool unknown: root.page !== undefined && root.page.unknown

    readonly property string title: {
        switch (root.cs) {
        case "charging": return qsTr("Follow the card app on the terminal")
        case "approved": return root.unknown ? qsTr("It is not known whether the sale was recorded")
                                             : qsTr("Payment approved")
        case "cancelling": return qsTr("The sale was not recorded")
        case "cancelled": return qsTr("The card payment was cancelled")
        case "cancelFailed": return qsTr("The card payment could not be cancelled")
        case "failed": return qsTr("The card payment did not go through")
        }
        return ""
    }

    readonly property string body: {
        switch (root.cs) {
        case "charging":
            return qsTr("When the payment ends, the terminal returns here by itself.")
        case "approved":
            return root.unknown
                ? root.page.order.saleError + "\n"
                  + qsTr("The card was charged. Do not sell again: check the sale.")
                : qsTr("Recording the sale on the server…")
        case "cancelling":
            return card.message + "\n" + qsTr("Cancelling the card payment on the terminal…")
        case "cancelled":
            // motivul vine de la server, de obicei cu punct la sfârșit
            return qsTr("The sale was not recorded: %1. The money returns to the customer's card.")
                   .arg(card.message.replace(/[.\s]+$/, ""))
        case "cancelFailed":
            return card.message + "\n"
                   + qsTr("The money stays charged on the card. Try again; if it keeps failing, call the administrator.")
        case "failed":
            // „Încearcă din nou” n-a ajuns la server: plata nici n-a pornit
            if (root.page.order.saleError !== "")
                return root.page.order.saleError
            return card.message + "\n" + qsTr("Nothing was charged.")
        }
        return ""
    }

    readonly property color tone: {
        if (root.cs === "cancelFailed" || root.cs === "failed")
            return Theme.danger
        if (root.cs === "charging")
            return Theme.primary
        if (root.cs === "approved" && !root.unknown)
            return Theme.success
        return Theme.warning
    }
    readonly property bool isWarning: Qt.colorEqual(root.tone, Theme.warning)

    visible: root.title !== ""
    implicitHeight: column.implicitHeight + 24
    radius: 12
    color: root.isWarning ? Theme.warningSurface : Theme.surface
    border.color: root.isWarning ? Theme.warningLine : root.tone

    ColumnLayout {
        id: column

        anchors.fill: parent
        anchors.margins: 12
        spacing: 4

        Label {
            text: root.title
            color: root.tone
            font.bold: true
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Label {
            text: root.body.trim()
            color: Theme.textPrimary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
