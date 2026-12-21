import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../Gara.js" as Gara
import "../../Cash.js" as Cash

// Capul paginii de încasare: cât e de plată, ce scrie casierul (mare) și restul. Cât timp nu
// s-a scris nimic, suma e un „0” gri; când primit nu ajunge, se vede cât mai lipsește.
ColumnLayout {
    id: root

    property real total: 0
    // textul de pe calculator: „100”, „65.4”
    property string entry: ""

    readonly property real received: Cash.value(root.entry)
    readonly property real change: Cash.change(root.received, root.total)

    spacing: 2

    Label {
        text: qsTr("To pay %1").arg(Gara.money(root.total))
        font.pixelSize: 15 * Theme.fontScale
        color: Theme.textSecondary
        horizontalAlignment: Text.AlignHCenter
        Layout.fillWidth: true
    }

    RowLayout {
        spacing: 6
        Layout.alignment: Qt.AlignHCenter

        Label {
            text: root.entry === "" ? "0" : root.entry
            font.pixelSize: 48 * Theme.fontScale
            font.bold: true
            color: root.entry === "" ? Theme.textSecondary : Theme.textPrimary
        }

        Label {
            text: "lei"
            font.pixelSize: 20 * Theme.fontScale
            color: Theme.textSecondary
            Layout.alignment: Qt.AlignBaseline
        }
    }

    // Restul stă pe o etichetă verde, ca „Achitat” din UnaWaiter. Înălțimea e aceeași în toate
    // stările, ca tastatura de dedesubt să nu sară cât se scrie suma.
    Rectangle {
        readonly property bool enough: root.received >= 0 && root.change >= 0

        implicitWidth: changeLabel.implicitWidth + 36
        implicitHeight: changeLabel.implicitHeight + 10
        radius: height / 2
        color: enough ? Theme.paid : "transparent"
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: root.width

        Label {
            id: changeLabel

            anchors.centerIn: parent
            text: root.received < 0 ? qsTr("Enter the amount received")
                                    : (root.change >= 0 ? qsTr("Change %1").arg(Gara.money(root.change))
                                                        : qsTr("Short by %1").arg(Gara.money(-root.change)))
            font.pixelSize: 20 * Theme.fontScale
            font.bold: root.received >= 0
            color: root.received < 0 ? Theme.textSecondary : (parent.enough ? "white" : Theme.danger)
        }
    }
}
