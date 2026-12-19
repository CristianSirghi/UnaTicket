import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../theme"
import "../HistoryText.js" as HT

// Starea unei vânzări din istoric: reușită (verde), de rezolvat (portocaliu), eșuată (roșu).
Rectangle {
    id: root

    property string kind: "ok"

    readonly property color tone: root.kind === "ok" ? Theme.success
                                : root.kind === "problem" ? Theme.warning : Theme.danger

    implicitWidth: label.implicitWidth + 14
    implicitHeight: label.implicitHeight + 6
    radius: 8
    color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, Theme.darkMode ? 0.22 : 0.13)

    Label {
        id: label

        anchors.centerIn: parent
        text: HT.kindText(root.kind)
        font.pixelSize: 11 * Theme.fontScale
        font.bold: true
        color: root.tone
    }
}
