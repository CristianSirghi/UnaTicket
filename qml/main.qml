import QtQuick 2.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.15
import Qt.labs.settings 1.0
import "theme"
import "start" as Start
import "settings" as SettingsPages

ApplicationWindow {
    id: appWindow

    width: 360
    height: 720
    visible: true
    title: "UnaTicket"
    color: Theme.background

    // Limba: sursa qsTr() e în engleză; terminalele SmartOne merg implicit în română.
    property string language: "ro"

    Settings {
        property alias language: appWindow.language
    }

    Binding {
        target: Theme
        property: "systemDark"
        value: systemTheme.dark
    }

    Component.onCompleted: translationManager.setLanguage(appWindow.language)

    StackView {
        id: stack

        anchors.fill: parent
        initialItem: homePage
    }

    Component {
        id: homePage

        Start.HomePage {
            onTerminalRequested: stack.push(terminalPage)
        }
    }

    Component {
        id: terminalPage

        SettingsPages.TerminalPage {
            onBackRequested: stack.pop()
        }
    }

    // Butonul „Înapoi” al terminalului: o pagină în urmă, nu ieșirea din aplicație.
    onClosing: {
        if (stack.depth > 1) {
            close.accepted = false
            stack.pop()
        }
    }
}
