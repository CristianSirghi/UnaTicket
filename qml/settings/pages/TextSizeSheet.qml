import QtQuick 2.15
import "../../theme"
import "../../components/controls" as Components

// Mărimea textului: Theme.fontScale, cu care paginile își înmulțesc fonturile.
Components.OptionSheet {
    id: root

    readonly property string currentText: {
        for (var i = 0; i < root.options.length; ++i) {
            if (root.same(root.options[i].value, Theme.fontScale))
                return root.options[i].text
        }
        return ""
    }

    title: qsTr("Text size")
    options: [
        { text: qsTr("Small"), value: 0.9 },
        { text: qsTr("Normal"), value: 1.0 },
        { text: qsTr("Large"), value: 1.15 },
        { text: qsTr("Extra large"), value: 1.3 }
    ]
    current: Theme.fontScale
    onChosen: Theme.fontScale = value
}
