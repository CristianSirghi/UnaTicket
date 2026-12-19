import QtQuick 2.15
import "../../../components/controls" as Components

// Înainte de plată: fără hârtie banii s-ar lua, dar bonul fiscal și biletele n-ar ieși.
// check(action) face acțiunea pe loc dacă e hârtie (sau dacă aparatul n-are imprimanta SmartOne);
// altfel întreabă, iar „Am pus hârtie” verifică din nou înainte să continue.
Components.ConfirmDialog {
    id: root

    property var action: null
    // a doua întrebare la rând: hârtia tot nu se vede
    property bool again: false

    title: qsTr("No paper in the printer")
    text: root.again
          ? qsTr("Still no paper. Check that the roll is in and the cover is closed.")
          : qsTr("Put in a new roll before the payment. Otherwise the money is taken, but the receipt and the tickets do not print.")
    acceptText: qsTr("Paper is in")

    function paperOk() {
        return !smartOnePrinter.available || smartOnePrinter.hasPaper()
    }

    function check(action) {
        if (root.paperOk()) {
            action()
            return
        }
        root.action = action
        root.again = false
        root.open()
    }

    onAccepted: {
        if (!root.paperOk()) {
            root.again = true
            root.open()
            return
        }
        var action = root.action
        root.action = null
        if (action)
            action()
    }
}
