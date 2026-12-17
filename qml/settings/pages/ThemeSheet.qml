import QtQuick 2.15
import "../../theme"
import "../../components/controls" as Components

// Tema: doar Luminoasă / Întunecată. SmartOne (Android 9) nu are temă de sistem,
// deci „ca sistemul” ar fi mereu luminoasă. Se salvează în Theme (Settings).
Components.OptionSheet {
    id: root

    readonly property string currentText: Theme.darkMode ? qsTr("Dark") : qsTr("Light")

    title: qsTr("Theme")
    options: [
        { text: qsTr("Light"), value: "light" },
        { text: qsTr("Dark"), value: "dark" }
    ]
    current: Theme.darkMode ? "dark" : "light"
    onChosen: Theme.themeMode = value
}
