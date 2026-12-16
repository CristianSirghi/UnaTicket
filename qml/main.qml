import QtQuick 2.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.15
import Qt.labs.settings 1.0
import "theme"
import "start" as Start
import "settings" as SettingsPages
import "sale" as Sale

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
            onSellRequested: stack.push(gara.loggedIn ? destinationsPage : loginPage)
            onTerminalRequested: stack.push(terminalPage)
            onServerRequested: stack.push(serverPage)
        }
    }

    Component {
        id: loginPage

        Sale.LoginPage {
            onBackRequested: stack.pop()
            onSettingsRequested: stack.push(serverPage)
            onLoggedIn: stack.replace(destinationsPage)
        }
    }

    Component {
        id: destinationsPage

        Sale.DestinationsPage {
            onBackRequested: stack.pop()
            onLogoutRequested: {
                gara.logout()
                stack.pop(null)
            }
            onDestinationChosen: stack.push(tripsPage, { day: day, destId: destId, destName: destName })
        }
    }

    Component {
        id: tripsPage

        Sale.TripsPage {
            onBackRequested: stack.pop()
            onTripChosen: stack.push(seatsPage, { day: day, destId: destId, destName: destName, trip: trip })
        }
    }

    Component {
        id: seatsPage

        Sale.SeatsPage {
            onBackRequested: stack.pop()
        }
    }

    Component {
        id: terminalPage

        SettingsPages.TerminalPage {
            onBackRequested: stack.pop()
        }
    }

    Component {
        id: serverPage

        SettingsPages.ServerPage {
            onBackRequested: stack.pop()
        }
    }

    // Tokenul a expirat (sau e de la alt server): înapoi la start și logare din nou.
    Connections {
        target: gara

        function onSessionExpired(message) {
            stack.pop(null)
            stack.push(loginPage, { notice: message })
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
