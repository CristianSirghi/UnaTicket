import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"

// Tastatura numerică a aplicației: 1–9, punctul zecimal, 0 și ștergerea. Nu știe ce se scrie cu ea;
// trimite doar tasta. Ținută apăsat, ștergerea golește tot. Tastele cresc cu spațiul primit:
// pe pagina de încasare umplu tot ce rămâne sub sumă.
GridLayout {
    id: root

    // "." pentru sume cu bani, ca în restul aplicației (65.40 lei); gol pentru numere întregi
    property string decimalKey: "."

    signal keyPressed(string key)
    signal backspacePressed()
    signal cleared()

    columns: 3
    rowSpacing: 8
    columnSpacing: 8

    Repeater {
        model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", root.decimalKey, "0", "back"]

        delegate: Rectangle {
            id: key

            readonly property bool isBack: modelData === "back"
            readonly property bool isBlank: modelData === ""

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.minimumHeight: 48
            Layout.preferredHeight: 60
            radius: 12
            color: key.isBlank ? "transparent" : Theme.surface
            border.width: key.isBlank ? 0 : 1
            border.color: Theme.border
            opacity: root.enabled ? 1 : 0.45

            Label {
                anchors.centerIn: parent
                visible: !key.isBack
                text: modelData
                font.pixelSize: 26 * Theme.fontScale
                color: Theme.textPrimary
            }

            Image {
                anchors.centerIn: parent
                visible: key.isBack
                source: key.isBack ? "qrc:/icons/backspace.png" : ""
                width: 28
                height: 28
                sourceSize.width: 56
                sourceSize.height: 56
                smooth: true
            }

            TouchArea {
                anchors.fill: parent
                enabled: root.enabled && !key.isBlank
                pressAndHoldInterval: 500
                onClicked: key.isBack ? root.backspacePressed() : root.keyPressed(modelData)
                // după pressAndHold MouseArea nu mai trimite clicked: o cifră ținută mai mult
                // trebuie totuși scrisă
                onPressAndHold: key.isBack ? root.cleared() : root.keyPressed(modelData)
            }
        }
    }
}
