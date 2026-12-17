import QtQuick 2.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../theme"
import "../components/controls" as Components
import "../components/icons" as Icons

// Ecranul de start, pe tiparul din UnaWaiter: logo, setările sub roata dințată,
// o singură acțiune. Casierul deja logat ajunge direct la vânzare (main.qml); dacă se
// întoarce aici, butonul îl duce înapoi, fără logare.
Page {
    id: root

    signal signInRequested()
    signal settingsRequested()

    background: Rectangle { color: Theme.background }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        anchors.topMargin: 24 + safeArea.top
        anchors.bottomMargin: 24 + safeArea.bottom
        spacing: 24

        RowLayout {
            Layout.fillWidth: true

            Image {
                property real logoHeight: 18 * Theme.fontScale
                property real logoWidth: logoHeight * (660 / 249)

                source: "qrc:/icons/una_logo.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                Layout.preferredHeight: logoHeight
                Layout.preferredWidth: logoWidth
                sourceSize.width: logoWidth * Screen.devicePixelRatio
                sourceSize.height: logoHeight * Screen.devicePixelRatio
            }

            Item { Layout.fillWidth: true }

            Icons.IconSettings {
                color: Theme.textPrimary
                dark: Theme.darkMode
                onClicked: root.settingsRequested()
            }
        }

        Item { Layout.preferredHeight: 32 }

        Label {
            text: "UNA.md | Transport"
            font.pixelSize: 12 * Theme.fontScale
            color: Theme.textSecondary
            Layout.alignment: Qt.AlignHCenter
        }

        Image {
            // desenul: resources/icons/src/bus.svg, randat în bus.png (960×1044)
            property real iconHeight: 128 * Theme.fontScale
            property real iconWidth: iconHeight * (960 / 1044)

            source: "qrc:/icons/bus.png"
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            Layout.preferredWidth: iconWidth
            Layout.preferredHeight: iconHeight
            Layout.alignment: Qt.AlignHCenter
            sourceSize.width: iconWidth * Screen.devicePixelRatio
            sourceSize.height: iconHeight * Screen.devicePixelRatio
        }

        Label {
            text: qsTr("Welcome")
            font.pixelSize: 22 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            Layout.alignment: Qt.AlignHCenter
        }

        Item { Layout.fillHeight: true }

        Label {
            visible: gara.loggedIn
            text: qsTr("%1 · casa %2").arg(gara.cashierName).arg(gara.casa)
            font.pixelSize: 13 * Theme.fontScale
            color: Theme.textSecondary
            Layout.alignment: Qt.AlignHCenter
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            radius: 26
            color: Theme.surface

            Label {
                anchors.centerIn: parent
                text: gara.loggedIn ? qsTr("Continue") : qsTr("Sign in")
                color: Theme.primary
                font.pixelSize: 16 * Theme.fontScale
                font.bold: true
            }

            Components.TouchArea {
                anchors.fill: parent
                onClicked: root.signInRequested()
            }
        }

        Label {
            text: qsTr("Version %1").arg(appVersion)
            font.pixelSize: 11 * Theme.fontScale
            color: Theme.textSecondary
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
