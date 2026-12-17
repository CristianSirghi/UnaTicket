import QtQuick 2.15
import "../../components/controls" as Components

// Limba aplicației. Valoarea e ținută și aplicată de main.qml (translationManager),
// aici doar se alege: current vine de afară, alegerea pleacă prin chosen().
Components.OptionSheet {
    id: root

    readonly property string currentText: textFor(root.current)

    function textFor(value) {
        for (var i = 0; i < root.options.length; ++i) {
            if (root.same(root.options[i].value, value))
                return root.options[i].text
        }
        return ""
    }

    title: qsTr("Language")
    // numele limbilor rămân în limba lor, netraduse
    options: [
        { text: "Română", value: "ro" },
        { text: "Русский", value: "ru" }
    ]
}
