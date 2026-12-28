import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components
import "../../Gara.js" as Gara

// Un calendar care urcă de jos. Implicit ziua plecării: de azi până la Gara.maxDaysAhead, fără
// zilele trecute. Istoricul îl folosește înapoi (firstDay negativ, lastDay 0). Atingerea unei zile
// o trimite prin chosen() și închide calendarul.
Drawer {
    id: root

    property var selected: Gara.today()
    // zilele arătate, față de azi
    property int firstDay: 0
    property int lastDay: Gara.maxDaysAhead
    property string title: qsTr("Departure day")

    signal chosen(var day)

    readonly property var weekDays: [qsTr("Mo"), qsTr("Tu"), qsTr("We"), qsTr("Th"),
                                     qsTr("Fr"), qsTr("Sa"), qsTr("Su")]

    // zilele arătate; se refac la deschidere, că pagina poate sta deschisă de ieri
    property var days: root.cells()

    onAboutToShow: root.days = root.cells()

    // celule: întâi golurile până la ziua săptămânii de azi (luni = 0), apoi zilele
    function cells() {
        var first = Gara.addDays(Gara.today(), root.firstDay)
        var out = []
        var offset = (first.getDay() + 6) % 7
        for (var i = 0; i < offset; ++i)
            out.push(null)
        for (var n = 0; n <= root.lastDay - root.firstDay; ++n)
            out.push(Gara.addDays(first, n))
        return out
    }

    edge: Qt.BottomEdge
    dragMargin: 0
    modal: true
    padding: 0
    width: ApplicationWindow.window ? ApplicationWindow.window.width : 360
    height: column.implicitHeight + 16 + safeArea.bottom

    Overlay.modal: Rectangle { color: "#66000000" }

    background: Rectangle {
        color: Theme.surface
        radius: 20

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.radius
            color: parent.color
        }
    }

    ColumnLayout {
        id: column

        width: root.availableWidth
        spacing: 0

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            Layout.preferredWidth: 36
            Layout.preferredHeight: 4
            radius: 2
            color: Theme.border
        }

        Label {
            text: root.title
            font.pixelSize: 17 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            Layout.leftMargin: 20
            Layout.topMargin: 14
            Layout.bottomMargin: 10
        }

        GridLayout {
            columns: 7
            rowSpacing: 4
            columnSpacing: 0
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12

            Repeater {
                model: root.weekDays

                Label {
                    text: modelData
                    font.pixelSize: 12 * Theme.fontScale
                    color: Theme.textSecondary
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.bottomMargin: 4
                }
            }

            Repeater {
                model: root.days

                Item {
                    id: cell

                    readonly property var day: modelData
                    readonly property bool isSelected: day !== null
                                                       && Gara.daysFromToday(day) === Gara.daysFromToday(root.selected)
                    readonly property bool isToday: day !== null && Gara.daysFromToday(day) === 0
                    // luna se scrie sub azi, sub prima zi arătată și sub fiecare 1 al lunii
                    readonly property bool showMonth: day !== null && (isToday || day.getDate() === 1
                                                                       || Gara.daysFromToday(day) === root.firstDay)

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 46

                    Rectangle {
                        anchors.centerIn: parent
                        width: 42
                        height: 42
                        radius: 21
                        visible: cell.day !== null
                        color: cell.isSelected ? Theme.primary : "transparent"
                        border.color: cell.isToday && !cell.isSelected ? Theme.primary : "transparent"

                        Column {
                            anchors.centerIn: parent

                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: cell.day !== null ? cell.day.getDate() : ""
                                font.pixelSize: 15 * Theme.fontScale
                                font.bold: cell.isSelected || cell.isToday
                                color: cell.isSelected ? "white" : Theme.textPrimary
                            }

                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: cell.showMonth
                                text: cell.day !== null ? Qt.formatDate(cell.day, "MMM") : ""
                                font.pixelSize: 9 * Theme.fontScale
                                color: cell.isSelected ? "white" : Theme.textSecondary
                            }
                        }
                    }

                    Components.TouchArea {
                        anchors.fill: parent
                        circular: true
                        enabled: cell.day !== null
                        onClicked: {
                            root.chosen(cell.day)
                            root.close()
                        }
                    }
                }
            }
        }
    }
}
