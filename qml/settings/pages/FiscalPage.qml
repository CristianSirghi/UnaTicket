import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../theme"
import "../../components/controls" as Components
import "../components" as SettingsUi

// Bonul fiscal: litera TVA, departamentul și numărul următor de document trimis aparatului.
// Totul stă în FiscalController (QSettings); pagina doar îl arată și îl schimbă.
Page {
    id: root

    // numărul afișat; se salvează doar dacă a fost schimbat, altfel contorul (care crește la
    // fiecare bon) s-ar putea da înapoi
    property string shownNumber: ""

    signal backRequested()

    // Câmpurile nu sunt legate de `fiscal`: orice setare schimbată ar șterge ce se scrie în ele.
    function show() {
        root.shownNumber = String(fiscal.nextDocNumber)
        departmentField.text = fiscal.department
        docField.text = root.shownNumber
    }

    function save() {
        fiscal.department = departmentField.text
        var n = parseInt(docField.text, 10)
        if (n > 0 && docField.text !== root.shownNumber)
            fiscal.nextDocNumber = n
        root.show()
    }

    // săgeata din pagină și butonul „Înapoi” al terminalului (main.qml) salvează la fel
    function goBack() {
        root.save()
        root.backRequested()
    }

    Component.onCompleted: root.show()

    background: Rectangle { color: Theme.background }

    header: Components.PageHeader {
        title: qsTr("Fiscal terminal")
        onBackRequested: root.goBack()
    }

    Flickable {
        id: flick

        anchors.fill: parent
        contentWidth: width
        contentHeight: form.height + 32 + safeArea.bottom
        clip: true

        ColumnLayout {
            id: form

            x: 24
            y: 16
            width: flick.width - 48
            spacing: 12

            Label {
                text: qsTr("VAT rate on the receipt")
                color: Theme.textSecondary
            }

            SettingsUi.TaxLetterPicker {
                current: fiscal.taxLetter
                Layout.fillWidth: true
                onChosen: fiscal.taxLetter = letter
            }

            Label {
                text: qsTr("The terminal prints the rate it has programmed for this letter. Ask the accountant which letter applies to tickets.")
                color: Theme.textSecondary
                font.pixelSize: 13 * Theme.fontScale
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Label {
                text: qsTr("Department")
                color: Theme.textSecondary
                Layout.topMargin: 8
            }

            Components.FormField {
                id: departmentField

                inputMethodHints: Qt.ImhNoPredictiveText
                Layout.fillWidth: true
            }

            Label {
                text: qsTr("Next document number")
                color: Theme.textSecondary
                Layout.topMargin: 8
            }

            Components.FormField {
                id: docField

                inputMethodHints: Qt.ImhDigitsOnly
                validator: IntValidator { bottom: 1 }
                Layout.fillWidth: true
            }

            Label {
                text: qsTr("The terminal accepts only numbers from its own sequence. If a receipt fails with \"Invalid docNumber\", set the number the terminal expects.")
                color: Theme.textSecondary
                font.pixelSize: 13 * Theme.fontScale
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Label {
                text: !fiscal.required
                      ? qsTr("This device is not a SmartOne terminal: tickets are sold without a fiscal receipt.")
                      : fiscal.serviceAvailable
                        ? qsTr("The fiscal service responds.")
                        : qsTr("The fiscal service does not respond.")
                color: !fiscal.required ? Theme.warning
                                        : fiscal.serviceAvailable ? Theme.success : Theme.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Layout.topMargin: 8
            }

            Components.PrimaryButton {
                visible: fiscal.required
                text: qsTr("Save and check")
                secondary: true
                Layout.fillWidth: true
                onClicked: {
                    root.save()
                    fiscal.probe()
                }
            }
        }
    }
}
