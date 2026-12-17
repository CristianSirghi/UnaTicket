import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../Gara.js" as Gara

// Cât a dat clientul și restul. „Exact” e ales din start: pe producție un sfert din vânzări sunt
// cu suma exactă și casierii ocolesc câmpul „primit” (tastează 555). Urmează suma rotunjită în sus
// la leu, apoi doar bancnotele mai mari decât suma, și „Altă” pentru orice altă sumă.
// received: suma primită; -1 cât timp „Altă” e goală.
ColumnLayout {
    id: root

    property real total: 0
    property bool ready: false
    // "exact" | "other" | o sumă (număr)
    property var choice: "exact"

    readonly property real received: {
        if (root.choice === "exact")
            return root.total
        if (root.choice === "other") {
            var v = parseFloat(String(otherField.text).replace(",", "."))
            return isNaN(v) ? -1 : v
        }
        return Number(root.choice)
    }
    readonly property real change: Math.round((root.received - root.total) * 100) / 100

    readonly property var options: {
        var out = [{ value: "exact", text: qsTr("Exact") }]
        if (!root.ready)
            return out
        var round = Math.ceil(root.total - 0.001)
        if (round > root.total + 0.001)
            out.push({ value: round, text: String(round) })
        var bills = [50, 100, 200, 500, 1000]
        for (var i = 0; i < bills.length && out.length < 4; ++i)
            if (bills[i] > round)
                out.push({ value: bills[i], text: String(bills[i]) })
        out.push({ value: "other", text: qsTr("Other") })
        return out
    }

    function reset() {
        root.choice = "exact"
        otherField.text = ""
    }

    // altă sumă: o bancnotă aleasă care nu mai acoperă suma (s-a pus o reducere) revine la „Exact”
    onTotalChanged: {
        if (typeof root.choice === "number" && root.choice < root.total)
            root.choice = "exact"
    }

    spacing: 8

    Label {
        text: qsTr("Cash received")
        font.pixelSize: 13 * Theme.fontScale
        color: Theme.textSecondary
    }

    GridLayout {
        columns: 5
        columnSpacing: 6
        Layout.fillWidth: true

        Repeater {
            model: root.options

            delegate: Rectangle {
                readonly property bool on: modelData.value === root.choice

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 44
                radius: 10
                color: on ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.1) : Theme.surface
                border.width: on ? 2 : 1
                border.color: on ? Theme.primary : Theme.border
                opacity: root.enabled && root.ready ? 1 : 0.45

                Label {
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 6)
                    elide: Text.ElideRight
                    text: modelData.text
                    font.pixelSize: 15 * Theme.fontScale
                    font.bold: true
                    color: parent.on ? Theme.primary : Theme.textPrimary
                }

                Components.TouchArea {
                    anchors.fill: parent
                    enabled: root.enabled && root.ready
                    onClicked: {
                        root.choice = modelData.value
                        if (modelData.value === "other")
                            otherField.forceActiveFocus()
                    }
                }
            }
        }
    }

    Components.FormField {
        id: otherField

        visible: root.choice === "other"
        Layout.fillWidth: true
        placeholderText: qsTr("Amount received")
        inputMethodHints: Qt.ImhFormattedNumbersOnly
        validator: RegularExpressionValidator { regularExpression: /^\d{0,6}([.,]\d{0,2})?$/ }
    }

    RowLayout {
        visible: root.ready
        Layout.fillWidth: true

        Label {
            text: qsTr("Change")
            font.pixelSize: 15 * Theme.fontScale
            color: Theme.textSecondary
            Layout.fillWidth: true
        }

        Label {
            text: root.received < 0 ? "—"
                                    : (root.change >= 0 ? Gara.money(root.change) : qsTr("not enough"))
            font.pixelSize: 22 * Theme.fontScale
            font.bold: true
            color: root.received >= 0 && root.change < 0 ? Theme.danger : Theme.success
        }
    }
}
