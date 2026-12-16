import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../theme"

TextField {
    id: root

    implicitHeight: 52
    font.pixelSize: 17 * Theme.fontScale
    color: Theme.textPrimary
    placeholderTextColor: Theme.textSecondary
    leftPadding: 14
    rightPadding: 14
    selectByMouse: true

    background: Rectangle {
        radius: 12
        color: Theme.surface
        border.width: root.activeFocus ? 2 : 1
        border.color: root.activeFocus ? Theme.primary : Theme.border
    }
}
