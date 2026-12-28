import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../theme"
import "../components/controls" as Components
import "components" as SettingsUi
import "pages" as SettingsPages

// Ecranul de setări (roata de pe start): doar lista de rânduri. Fiecare setare stă în
// fișierul ei din pages/ (lista care urcă de jos, pagina serverului, terminalul fiscal,
// biletul de probă),
// rândurile și cardurile în components/.
Page {
    id: root

    // limba e ținută de main.qml, care o și aplică
    property string language: "ro"

    signal backRequested()
    signal languageRequested(string code)
    signal serverRequested()
    signal fiscalRequested()

    background: Rectangle { color: Theme.background }

    // butonul „Înapoi” al terminalului (main.qml): ca săgeata din pagină
    function goBack() {
        root.backRequested()
    }

    Flickable {
        id: flick

        anchors.fill: parent
        contentWidth: width
        contentHeight: content.height + 24 + safeArea.bottom
        clip: true

        ColumnLayout {
            id: content

            x: 20
            y: safeArea.top + 8
            width: flick.width - 40
            spacing: 0

            Components.BackButton {
                color: Theme.textPrimary
                Layout.preferredHeight: 48
                Layout.leftMargin: 4
                onClicked: root.backRequested()
            }

            Label {
                text: qsTr("Settings")
                font.pixelSize: 26 * Theme.fontScale
                font.bold: true
                color: Theme.textPrimary
                Layout.leftMargin: 4
                Layout.topMargin: 4
                Layout.bottomMargin: 20
            }

            SettingsUi.SettingsGroup {
                SettingsUi.SettingsRow {
                    icon: "qrc:/icons/set_language.png"
                    text: qsTr("Language")
                    value: languageSheet.currentText
                    onClicked: languageSheet.open()
                }

                SettingsUi.SettingsDivider {}

                SettingsUi.SettingsRow {
                    icon: "qrc:/icons/set_theme.png"
                    text: qsTr("Theme")
                    value: themeSheet.currentText
                    onClicked: themeSheet.open()
                }

                SettingsUi.SettingsDivider {}

                SettingsUi.SettingsRow {
                    icon: "qrc:/icons/set_textsize.png"
                    text: qsTr("Text size")
                    value: textSizeSheet.currentText
                    onClicked: textSizeSheet.open()
                }
            }

            SettingsUi.SettingsGroup {
                Layout.topMargin: 16

                SettingsUi.SettingsRow {
                    icon: "qrc:/icons/set_server.png"
                    text: qsTr("Server and device")
                    value: gara.deviceName
                    onClicked: root.serverRequested()
                }

                SettingsUi.SettingsDivider {}

                SettingsUi.SettingsRow {
                    icon: "qrc:/icons/set_printer.png"
                    text: qsTr("Fiscal terminal")
                    value: fiscal.taxLetter !== "" ? qsTr("VAT %1").arg(fiscal.taxLetter) : qsTr("Not set")
                    valueColor: fiscal.required && fiscal.taxLetter === "" ? Theme.warning : Theme.textSecondary
                    onClicked: root.fiscalRequested()
                }

                SettingsUi.SettingsDivider { visible: testTicket.available }

                SettingsUi.SettingsRow {
                    visible: testTicket.available
                    enabled: !testTicket.busy
                    icon: "qrc:/icons/set_printer.png"
                    text: qsTr("Test ticket")
                    value: testTicket.stateText
                    valueColor: testTicket.stateColor
                    showChevron: false
                    onClicked: testTicket.printTicket()
                }

                SettingsUi.SettingsDivider {}

                // jurnalul aplicației pe server, ca să se citească fără cablu
                SettingsUi.SettingsRow {
                    enabled: !logUpload.busy && gara.loggedIn
                    icon: "qrc:/icons/set_log.png"
                    text: qsTr("Send the log")
                    value: logUpload.stateText
                    valueColor: logUpload.stateColor
                    showChevron: false
                    onClicked: logUpload.send()
                }
            }

            Label {
                text: qsTr("Version %1").arg(appVersion)
                font.pixelSize: 12 * Theme.fontScale
                color: Theme.textSecondary
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 24
            }

            // se dictează la telefon, când un aparat e oprit sau trebuie găsit în registru
            Label {
                text: qsTr("Device ID: %1").arg(licenseGuard.deviceId)
                font.pixelSize: 12 * Theme.fontScale
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WrapAnywhere
                Layout.fillWidth: true
                Layout.topMargin: 4
            }
        }
    }

    SettingsPages.LanguageSheet {
        id: languageSheet

        current: root.language
        onChosen: root.languageRequested(value)
    }

    SettingsPages.ThemeSheet {
        id: themeSheet
    }

    SettingsPages.TextSizeSheet {
        id: textSizeSheet
    }

    SettingsPages.TestTicket {
        id: testTicket
    }

    SettingsPages.LogUpload {
        id: logUpload
    }
}
