import QtQuick 2.15
import "../../theme"
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    id: root

    property string title: ""

    property bool backEnabled: true

    property Component trailing: null

    signal backRequested()

    // Plus insets-ul de sus (crestătura pe iPhone; 0 pe Android/desktop).
    height: 56 + safeArea.top

    RowLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 56

        Item { Layout.preferredWidth: 12 }

        BackButton {
            color: Theme.textPrimary
            enabled: root.backEnabled
            onClicked: root.backRequested()
        }

        Item { Layout.preferredWidth: 8 }

        Label {
            text: root.title
            font.pixelSize: 20 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Loader {
            id: trailingLoader

            sourceComponent: root.trailing
            Layout.alignment: Qt.AlignVCenter
            // `item`, nu `active`: Loader.active e true și fără sourceComponent.
            Layout.leftMargin: trailingLoader.item ? 12 : 0
        }

        Item { Layout.preferredWidth: 12 }
    }
}
