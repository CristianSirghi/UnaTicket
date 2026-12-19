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
    readonly property color success: darkMode ? "#3FC463" : "#2E9E4A"
    readonly property color danger: darkMode ? "#E57373" : "#E53935"
    readonly property color warning: darkMode ? "#F2A54A" : "#E08600"
    // locul rezervat din schema locurilor: portocaliu foarte deschis, conturul e warning
    readonly property color reservedFill: darkMode ? "#3A2E1C" : "#FDF1E0"
    // Același albastru ca splash-ul Android (android/res/values/colors.xml)
    readonly property color splashBackground: "#516894"

    property real fontScale: 1.0

    property var _persist: Settings {
        property alias themeMode: root.themeMode
        property alias fontScale: root.fontScale
    }
}
