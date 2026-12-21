import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components
import "../../Gara.js" as Gara

// O plată cu cardul rămasă nelămurită (aplicația s-a închis în timpul ei): banii clientului pot
// fi luați fără bilet. Se lămurește înainte de o nouă plată cu cardul.
Rectangle {
    id: root

    signal resolveRequested()

    implicitHeight: column.implicitHeight + 24
    radius: 12
    color: Theme.warningSurface
    border.color: Theme.warningLine

    ColumnLayout {
        id: column

        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        Label {
            text: qsTr("A card payment of %1 (%2) was not finished. Resolve it before the next card payment.")
                  .arg(Gara.money(card.amount)).arg(card.label)
            color: Theme.warning
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Components.PrimaryButton {
            text: qsTr("Resolve the payment")
            Layout.fillWidth: true
            onClicked: root.resolveRequested()
        }
    }
}
