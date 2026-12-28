import QtQuick 2.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.15
import Qt.labs.settings 1.0
import "theme"
import "start" as Start
import "settings" as AppSettings
import "settings/pages" as SettingsPages
import "sale/pages" as Sale
import "history/pages" as History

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

    Component.onCompleted: {
        translationManager.setLanguage(appWindow.language)
        // Casierul rămas logat (tokenul e salvat) începe direct cu vânzarea;
        // dacă tokenul a expirat, prima cerere îl trimite la logare (onSessionExpired).
        if (gara.loggedIn)
            stack.push(destinationsPage, {}, StackView.Immediate)
    }

    StackView {
        id: stack

        anchors.fill: parent
        initialItem: welcomePage
    }

    Component {
        id: welcomePage

        Start.WelcomePage {
            onSignInRequested: stack.push(gara.loggedIn ? destinationsPage : loginPage)
            onSettingsRequested: stack.push(settingsPage)
        }
    }

    Component {
        id: settingsPage

        AppSettings.MainSetting {
            language: appWindow.language
            onBackRequested: {
                // serverul sau aparatul schimbat închide sesiunea: paginile de vânzare n-ar mai merge
                if (!gara.loggedIn && appWindow.pageNamed("destinations"))
                    appWindow.toLogin("")
                else
                    stack.pop()
            }
            onServerRequested: stack.push(serverPage)
            onFiscalRequested: stack.push(fiscalPage)
            onLanguageRequested: {
                appWindow.language = code
                translationManager.setLanguage(code)
            }
        }
    }

    Component {
        id: loginPage

        Start.LoginPage {
            onBackRequested: stack.pop()
            onLoggedIn: stack.replace(destinationsPage)
        }
    }

    Component {
        id: destinationsPage

        Sale.DestinationsPage {
            objectName: "destinations"
            onBackRequested: stack.pop()
            onLogoutRequested: {
                gara.logout()
                stack.pop(null)
            }
            onDestinationChosen: stack.push(tripsPage, { day: day, destId: destId, destName: destName })
            onHistoryRequested: stack.push(historyPage)
            onSettingsRequested: stack.push(settingsPage)
        }
    }

    Component {
        id: historyPage

        History.HistoryPage {
            onBackRequested: stack.pop()
            onSaleOpened: stack.push(saleDetailPage, { history: history, opId: opId })
        }
    }

    Component {
        id: saleDetailPage

        History.SaleDetailPage {
            onBackRequested: stack.pop()
        }
    }

    Component {
        id: tripsPage

        Sale.TripsPage {
            objectName: "trips"
            onBackRequested: stack.pop()
            onTripChosen: stack.push(seatsPage, { day: day, destId: destId, destName: destName, trip: trip })
        }
    }

    Component {
        id: seatsPage

        Sale.SeatsPage {
            objectName: "seats"
            onBackRequested: stack.pop()
            onContinueRequested: stack.push(salePage, {
                day: day, destId: destId, destName: destName, trip: trip, seats: seats
            })
        }
    }

    // În fereastră, nu în pagina care o cere: pagina se închide aici.
    function toLogin(notice) {
        stack.pop(null)
        stack.push(loginPage, { notice: notice })
    }

    // Pagina din stivă cu acest objectName (null dacă nu e).
    function pageNamed(name) {
        return stack.find(function (item) { return item.objectName === name })
    }

    Component {
        id: salePage

        Sale.SalePage {
            objectName: "sale"
            onBackRequested: stack.pop()
            onCashRequested: stack.push(cashPage, {
                order: order, params: params, trip: trip, destName: destName, ticketCount: seats.length
            })
            onCardRequested: stack.push(cardPage, {
                order: order, params: params, trip: trip, destName: destName, ticketCount: seats.length,
                recover: recover
            })
            onSaleDone: {
                // vânzarea se încheie pe pagina de încasare: rezultatul ia locul ei și al vânzării
                stack.pop(appWindow.pageNamed("sale"), StackView.Immediate)
                // label: destinația plății cu cardul reluate după repornire (alta decât a paginii)
                stack.replace(resultPage, { result: result, destName: result.label || destName })
            }
            onReprintRequested: stack.push(resultPage, { reprint: true, result: { bilete: [ticket] } })
            onFiscalSettingsRequested: stack.push(fiscalPage)
            onReloadRequested: {
                var page = appWindow.pageNamed(what === "curse" ? "trips" : "seats")
                if (page) {
                    stack.pop(page)
                    page.reloadFor(message)
                } else {
                    stack.pop()
                }
            }
        }
    }

    Component {
        id: cashPage

        Sale.CashPage {
            onBackRequested: stack.pop()
        }
    }

    Component {
        id: cardPage

        Sale.CardPage {
            onBackRequested: stack.pop()
        }
    }

    Component {
        id: resultPage

        Sale.ResultPage {
            onNewSaleRequested: {
                // retipărirea se întoarce la vânzare; după o vânzare, la alegerea destinației
                var page = reprint ? null : appWindow.pageNamed("destinations")
                if (page)
                    stack.pop(page)
                else
                    stack.pop()
            }
        }
    }

    Component {
        id: serverPage

        SettingsPages.ServerPage {
            onBackRequested: stack.pop()
        }
    }

    Component {
        id: fiscalPage

        SettingsPages.FiscalPage {
            onBackRequested: stack.pop()
        }
    }

    // Tokenul a expirat (sau e de la alt server): înapoi la start și logare din nou.
    Connections {
        target: gara

        function onSessionExpired(message) {
            appWindow.toLogin(message)
        }
    }

    // Butonul „Înapoi” al terminalului: o pagină în urmă, nu ieșirea din aplicație.
    onClosing: {
        // locked: pagina nu se închide cât vânzarea e în lucru (cardul, răspunsul serverului, tipărirea)
        var page = stack.currentItem
        if (page && page.locked === true) {
            close.accepted = false
            return
        }
        if (stack.depth > 1) {
            close.accepted = false
            // goBack: pagina iese la fel ca din săgeata ei (rezultatul duce la destinații, nu la locuri)
            if (page && typeof page.goBack === "function")
                page.goBack()
            else
                stack.pop()
        }
    }
}
