import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"

// Aparatul n-are rețea (`network`): nu se vinde până revine. Se ascunde singur când revine.
Rectangle {
    id: root

    visible: !network.online
    implicitHeight: visible ? label.implicitHeight + 20 : 0
    radius: 10
    color: Theme.surface
    border.color: Theme.danger

    Label {
        id: label

        anchors.fill: parent
        anchors.margins: 10
        text: qsTr("No Internet. Sales are paused until the connection is back.")
        color: Theme.danger
        wrapMode: Text.WordWrap
        verticalAlignment: Text.AlignVCenter
    }
}
