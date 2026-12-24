pragma Singleton
import QtQuick 2.15
import Qt.labs.settings 1.0

// Aceleași culori de bază ca UnaWaiter; paleta proprie a biletelor vine odată cu machetele.
QtObject {
    id: root

    // "auto" urmează terminalul (systemDark e legat din main.qml), "light"/"dark" îl ignoră.
    property string themeMode: "auto"
    property bool systemDark: false
    readonly property bool darkMode: themeMode === "dark"
                                     || (themeMode === "auto" && systemDark)

    readonly property color background: darkMode ? "#15171B" : "#F5F6F8"
    readonly property color surface: darkMode ? "#1E2128" : "#FFFFFF"
    readonly property color primary: darkMode ? "#54A0EB" : "#516894"
    readonly property color textPrimary: darkMode ? "#F0F1F3" : "#1B1F24"
    readonly property color textSecondary: darkMode ? "#9AA0A8" : "#6B7280"
    readonly property color border: darkMode ? "#2A2D33" : "#E1E4E8"
    readonly property color danger: darkMode ? "#E57373" : "#E53935"

    // Culorile Oxanei din UnaWaiter (Theme.orders*). Avertizările nu mai sunt portocalii:
    // text albastru-gri, iar casetele au și fundal, și chenar.
    readonly property color warning: darkMode ? "#D3DEEB" : "#355780"
    readonly property color warningSurface: darkMode ? "#364354" : "#E4EAF3"
    readonly property color warningLine: darkMode ? "#7890AC" : "#CDD7E7"
    // Verdele etichetei „Achitat”: `paid` doar ca fundal, cu text alb; `success` pentru text,
    // aceeași nuanță, mai închisă ziua (pe fundal deschis `paid` nu s-ar citi).
    readonly property color paid: darkMode ? "#83A99A" : "#86A99B"
    readonly property color success: darkMode ? "#83A99A" : "#4E7465"

    // Schema locurilor, pentru tema deschisă: liber și ocupat de la Gheorghe (18.12.2026), verdele
    // și roșul (ales, rezervat) din tabelul Oxanei (22.12.2026); cele întunecate sunt făcute
    // după ele. Fiecare stare: fundal, chenar, text.
    readonly property color seatFree: darkMode ? "#1E2128" : "#FFFFFF"
    readonly property color seatFreeLine: darkMode ? "#4A5568" : "#C9D3E3"
    readonly property color seatFreeText: darkMode ? "#F0F1F3" : "#1F2A44"
    readonly property color seatChosen: darkMode ? "#5CA572" : "#76B88A"
    readonly property color seatChosenLine: darkMode ? "#76B88A" : "#5CA572"
    readonly property color seatChosenText: "#FFFFFF"
    readonly property color seatTaken: darkMode ? "#343B48" : "#C5CEDD"
    readonly property color seatTakenLine: darkMode ? "#414A5A" : "#B4BFD2"
    readonly property color seatTakenText: darkMode ? "#8C99B0" : "#5B6B86"
    readonly property color seatReserved: darkMode ? "#4A2A2A" : "#F5D5D5"
    readonly property color seatReservedLine: darkMode ? "#7A4545" : "#DDAAAA"
    readonly property color seatReservedText: darkMode ? "#EBB0B0" : "#A34B4B"
    // Același albastru ca splash-ul Android (android/res/values/colors.xml)
    readonly property color splashBackground: "#516894"

    property real fontScale: 1.0

    property var _persist: Settings {
        property alias themeMode: root.themeMode
        property alias fontScale: root.fontScale
    }
}
