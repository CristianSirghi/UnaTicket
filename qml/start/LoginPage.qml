import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../theme"
import "../components/controls" as Components

// Logarea casierului: utilizatorul și parola din garaCPer (T0USERS, ISUSERVALID).
// Casa vine din aparat (setări, roata de pe ecranul de start), nu se alege aici.
Page {
    id: root

    // Arătat sus când pagina e deschisă după expirarea sesiunii.
    property string notice: ""

    property int requestId: 0
    property bool busy: false
    property string errorText: ""

    signal loggedIn()
    signal backRequested()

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
        id: flick

        anchors.fill: parent
        contentWidth: width
        contentHeight: form.height + 24 + safeArea.bottom
        clip: true

        ColumnLayout {
            id: form

            x: 24
            y: safeArea.top + 8
            width: flick.width - 48
            spacing: 0

            Components.BackButton {
                color: Theme.textPrimary
                enabled: !root.busy
                Layout.preferredHeight: 48
                Layout.alignment: Qt.AlignLeft
                onClicked: root.backRequested()
            }

            Rectangle {
                Layout.preferredWidth: 68
                Layout.preferredHeight: 68
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                radius: 34
                color: Theme.primary

                Image {
                    anchors.centerIn: parent
                    source: "qrc:/icons/user_white.png"
                    width: 34
                    height: 34
                    sourceSize.width: 68
                    sourceSize.height: 68
                    smooth: true
                }
            }

            Label {
                text: qsTr("Login")
                font.pixelSize: 22 * Theme.fontScale
                font.bold: true
                color: Theme.textPrimary
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 14
            }

            Label {
                text: qsTr("Enter your user and password")
                font.pixelSize: 14 * Theme.fontScale
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Layout.topMargin: 4
            }

            // sesiunea a expirat: o casetă albastru-gri, nu un rând pierdut printre câmpuri
            Rectangle {
                visible: root.notice !== ""
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.preferredHeight: noticeLabel.implicitHeight + 20
                radius: 10
                color: Theme.warningSurface
                border.color: Theme.warningLine

                Label {
                    id: noticeLabel

                    anchors.fill: parent
                    anchors.margins: 10
                    text: root.notice
                    color: Theme.warning
                    wrapMode: Text.WordWrap
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Components.FormField {
                id: userField

                Layout.fillWidth: true
                Layout.topMargin: 24
                iconSource: "qrc:/icons/user.png"
                placeholderText: qsTr("User")
                enabled: !root.busy
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                onAccepted: passwordField.forceActiveFocus()
            }

            Components.FormField {
                id: passwordField

                property bool revealed: false

                Layout.fillWidth: true
                Layout.topMargin: 12
                iconSource: "qrc:/icons/lock.png"
                trailingSpace: 34
                placeholderText: qsTr("Password")
                enabled: !root.busy
                echoMode: revealed ? TextInput.Normal : TextInput.Password
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
                onAccepted: root.submit()

                // ochiul: arată / ascunde parola, fără să ia focusul câmpului
                Item {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 52

                    Image {
                        anchors.centerIn: parent
                        source: passwordField.revealed ? "qrc:/icons/eye_off.png" : "qrc:/icons/eye.png"
                        width: 24
                        height: 24
                        sourceSize.width: 48
                        sourceSize.height: 48
                        smooth: true
                        opacity: eyeArea.pressed ? 0.45 : 1
                    }

                    MouseArea {
                        id: eyeArea

                        anchors.fill: parent
                        onClicked: passwordField.revealed = !passwordField.revealed
                    }
                }
            }

            Label {
                visible: root.errorText !== ""
                text: root.errorText
                color: Theme.danger
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
                Layout.topMargin: 12
            }

            Components.PrimaryButton {
                text: qsTr("Log in")
                busy: root.busy
                Layout.fillWidth: true
                Layout.topMargin: 20
                onClicked: root.submit()
            }

            Label {
                text: qsTr("Device %1").arg(gara.deviceName)
                color: Theme.textSecondary
                font.pixelSize: 12 * Theme.fontScale
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 16
            }
        }
    }

    Component.onCompleted: userField.forceActiveFocus()
}
