import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../theme"
import "../components/controls" as Components

// Logarea casierului: utilizatorul și parola din garaCPer (T0USERS, ISUSERVALID).
// Casa vine din aparat (setări), nu se alege aici.
Page {
    id: root

    // Arătat sus când pagina e deschisă după expirarea sesiunii.
    property string notice: ""

    property int requestId: 0
    property bool busy: false
    property string errorText: ""

    signal loggedIn()
    signal backRequested()
    signal settingsRequested()

    function submit() {
        if (root.busy)
            return
        if (userField.text.trim() === "" || passwordField.text === "") {
            root.errorText = qsTr("Enter the user and the password.")
            return
        }
        root.errorText = ""
        root.busy = true
        root.requestId = gara.login(userField.text, passwordField.text)
    }

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: qsTr("Cashier login")
        onBackRequested: root.backRequested()
    }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            root.busy = false
            if (ok) {
                passwordField.text = ""
                root.loggedIn()
            } else {
                root.errorText = message
                passwordField.text = ""
                passwordField.forceActiveFocus()
            }
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: form.implicitHeight + 48
        clip: true

        ColumnLayout {
            id: form

            x: 24
            y: 24
            width: parent.width - 48
            spacing: 14

            Label {
                visible: root.notice !== ""
                text: root.notice
                color: Theme.warning
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Label {
                text: qsTr("User")
                color: Theme.textSecondary
            }

            Components.FormField {
                id: userField

                Layout.fillWidth: true
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                onAccepted: passwordField.forceActiveFocus()
            }

            Label {
                text: qsTr("Password")
                color: Theme.textSecondary
            }

            Components.FormField {
                id: passwordField

                Layout.fillWidth: true
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
                onAccepted: root.submit()
            }

            Label {
                visible: root.errorText !== ""
                text: root.errorText
                color: Theme.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Components.PrimaryButton {
                text: qsTr("Log in")
                busy: root.busy
                Layout.fillWidth: true
                Layout.topMargin: 8
                onClicked: root.submit()
            }

            Label {
                text: qsTr("Device %1").arg(gara.deviceName)
                color: Theme.textSecondary
                font.pixelSize: 13 * Theme.fontScale
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 12
            }

            Components.PrimaryButton {
                text: qsTr("Server settings")
                secondary: true
                enabled: !root.busy
                Layout.fillWidth: true
                onClicked: root.settingsRequested()
            }
        }
    }

    Component.onCompleted: userField.forceActiveFocus()
}
