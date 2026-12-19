import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../../sale/Gara.js" as Gara
import "../HistoryText.js" as HT

// O vânzare din listă: ora, unde și câte locuri, plata și ce s-a întâmplat, suma și starea.
Item {
    id: root

    // o vânzare unită de History.merge
    property var item: ({})

    signal clicked()

    implicitHeight: row.implicitHeight + 24

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: Theme.border
    }

    RowLayout {
        id: row

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 12

        Label {
            text: root.item.ora || ""
            font.pixelSize: 13 * Theme.fontScale
            color: Theme.textSecondary
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: 44 * Theme.fontScale
        }

        ColumnLayout {
            spacing: 2
            Layout.fillWidth: true

            Label {
                text: [Gara.placeName(root.item.dest || "") || qsTr("Sale"), HT.seatsText(root.item)]
                      .filter(function (s) { return s !== "" }).join(" · ")
                font.pixelSize: 15 * Theme.fontScale
                font.bold: true
                color: Theme.textPrimary
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Label {
                text: HT.summary(root.item)
                font.pixelSize: 12 * Theme.fontScale
                color: root.item.kind === "ok" ? Theme.textSecondary
                     : root.item.kind === "problem" ? Theme.warning : Theme.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        ColumnLayout {
            spacing: 4
            Layout.alignment: Qt.AlignTop

            Label {
                text: Number(root.item.suma || 0).toFixed(2)
                font.pixelSize: 15 * Theme.fontScale
                font.bold: true
                color: root.item.kind === "failed" ? Theme.textSecondary : Theme.textPrimary
                font.strikeout: root.item.kind === "failed"
                Layout.alignment: Qt.AlignRight
            }

            StatusBadge {
                kind: root.item.kind || "ok"
                Layout.alignment: Qt.AlignRight
            }
        }
    }

    Components.TouchArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
