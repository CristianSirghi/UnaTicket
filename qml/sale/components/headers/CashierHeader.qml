import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components

// Capul paginilor de vânzare: casierul (inițiala, numele, casa), ziua aleasă și ieșirea.
// Ziua e colorată când nu e azi, ca vânzarea pe altă zi să nu treacă neobservată.
RowLayout {
    id: root

    property string dayText: ""
    property bool otherDay: false

    signal dayRequested()
    signal logoutRequested()

    spacing: 10

    Rectangle {
        Layout.preferredWidth: 38
        Layout.preferredHeight: 38
        radius: 19
        color: Theme.primary

        Label {
            anchors.centerIn: parent
            text: gara.cashierName.length > 0 ? gara.cashierName.charAt(0).toUpperCase() : "?"
            color: "white"
            font.pixelSize: 16 * Theme.fontScale
            font.bold: true
        }
    }

    ColumnLayout {
        spacing: 0
        Layout.fillWidth: true

        Label {
            text: gara.cashierName
            font.pixelSize: 15 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Label {
            text: qsTr("casa %1").arg(gara.casa)
            font.pixelSize: 12 * Theme.fontScale
            color: Theme.textSecondary
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }

    // ziua: o pastilă cu calendar
    Rectangle {
        Layout.preferredHeight: 36
        Layout.preferredWidth: dayRow.implicitWidth + 24
        radius: 18
        color: root.otherDay ? Theme.primary : Theme.surface
        border.color: root.otherDay ? Theme.primary : Theme.border

        RowLayout {
            id: dayRow

            anchors.centerIn: parent
            spacing: 6

            Image {
                source: "qrc:/icons/calendar.png"
                visible: !root.otherDay
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                sourceSize.width: 36
                sourceSize.height: 36
                smooth: true
            }

            Label {
                text: root.dayText
                font.pixelSize: 13 * Theme.fontScale
                font.bold: root.otherDay
                color: root.otherDay ? "white" : Theme.textPrimary
            }
        }

        Components.TouchArea {
            anchors.fill: parent
            onClicked: root.dayRequested()
        }
    }

    Item {
        Layout.preferredWidth: 40
        Layout.preferredHeight: 40

        Image {
            anchors.centerIn: parent
            source: "qrc:/icons/logout.png"
            width: 24
            height: 24
            sourceSize.width: 48
            sourceSize.height: 48
            smooth: true
            opacity: logoutArea.pressed ? 0.45 : 1
        }

        MouseArea {
            id: logoutArea

            anchors.fill: parent
            onClicked: root.logoutRequested()
        }
    }
}
