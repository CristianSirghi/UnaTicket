import QtQuick 2.15
import QtQuick.Layouts 1.15
import "../../theme"

// Un card alb cu rânduri de setări; rândurile (SettingsRow, SettingsDivider) se pun direct în el.
Rectangle {
    default property alias rows: rowsColumn.data

    Layout.fillWidth: true
    implicitHeight: rowsColumn.implicitHeight
    radius: 14
    color: Theme.surface
    border.color: Theme.border

    ColumnLayout {
        id: rowsColumn

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0
    }
}
