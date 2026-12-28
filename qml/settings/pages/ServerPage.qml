import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components

// Adresa serverului PHP și numele aparatului din T0COMPUTERS.
// Schimbarea oricăreia închide sesiunea casierului.
Page {
    id: root

    property int requestId: 0
    property bool busy: false
    property string resultText: ""
    property bool resultOk: false

    signal backRequested()

    function save() {
        // întâi citite amândouă, apoi scrise: prima scriere închide sesiunea
        var url = urlField.text
        var device = deviceField.text
        gara.serverUrl = url
        gara.deviceName = device
    }

    // săgeata din pagină și butonul „Înapoi” al terminalului (main.qml) salvează la fel
    function goBack() {
        root.save()
        root.backRequested()
    }

    function check() {
        root.save()
        root.busy = true
        root.resultText = ""
        root.requestId = gara.get("diag")
    }

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: qsTr("Server settings")
        onBackRequested: root.goBack()
    }

    Connections {
        target: gara

        function onReplied(requestId, ok, data, message) {
            if (requestId !== root.requestId)
                return
            root.busy = false
            root.resultOk = ok
            root.resultText = ok
                ? qsTr("Connected. Environment %1, database time %2.")
                      .arg(data.mediu).arg(data.oracle.ora_bazei)
                : message
        }
    }

    Flickable {
        id: flick

        anchors.fill: parent
        // lățimea din flick, înălțimea din height (nu implicitHeight): altfel etichetele
        // WordWrap se recalculează pe loc și dau binding loop pe contentHeight
        contentWidth: width
        contentHeight: form.height + 32 + safeArea.bottom
        clip: true

        ColumnLayout {
            id: form

            x: 24
            y: 16
            width: flick.width - 48
            spacing: 12

            Label {
                text: qsTr("Server address")
                color: Theme.textSecondary
            }

            Components.FormField {
                id: urlField

                text: gara.serverUrl
                font.pixelSize: 14 * Theme.fontScale
                inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                Layout.fillWidth: true
            }

            Label {
                text: qsTr("Device name")
                color: Theme.textSecondary
            }

            Components.FormField {
                id: deviceField

                text: gara.deviceName
                inputMethodHints: Qt.ImhNoPredictiveText
                Layout.fillWidth: true
            }

            Label {
                text: qsTr("The device must be registered by the administrator on its own cash desk. Changing these settings logs the cashier out.")
                color: Theme.textSecondary
                font.pixelSize: 13 * Theme.fontScale
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Components.PrimaryButton {
                text: qsTr("Save and check")
                busy: root.busy
                Layout.fillWidth: true
                Layout.topMargin: 8
                onClicked: root.check()
            }

            Label {
                visible: root.resultText !== ""
                text: root.resultText
                color: root.resultOk ? Theme.success : Theme.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
