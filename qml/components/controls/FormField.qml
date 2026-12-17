import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../theme"

// iconSource: iconiță gri în stânga câmpului (qrc:/icons/...); goală = fără iconiță.
// trailingSpace: loc liber în dreapta pentru un buton pus de pagină (ex. ochiul parolei).
TextField {
    id: root

    property url iconSource: ""
    property real trailingSpace: 0

    implicitHeight: 52
    font.pixelSize: 17 * Theme.fontScale
    color: Theme.textPrimary
    placeholderTextColor: Theme.textSecondary
    leftPadding: root.iconSource.toString() !== "" ? 48 : 14
    rightPadding: 14 + root.trailingSpace
    selectByMouse: true

    background: Rectangle {
        radius: 12
        color: Theme.surface
        border.width: root.activeFocus ? 2 : 1
        border.color: root.activeFocus ? Theme.primary : Theme.border

        Image {
            visible: root.iconSource.toString() !== ""
            source: root.iconSource
            width: 22
            height: 22
            sourceSize.width: 44
            sourceSize.height: 44
            smooth: true
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            opacity: root.activeFocus ? 1 : 0.8
        }
    }
}
