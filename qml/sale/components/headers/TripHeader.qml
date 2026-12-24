import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components
import "../../Gara.js" as Gara

// Capul paginilor de după alegerea cursei (locuri, vânzare): înapoi, „ora · stația”, urcarea
// (sau ruta, dacă serverul nu trimite urcarea; cu prețul, dacă showPrice) și ziua, doar când nu e azi.
RowLayout {
    id: root

    property var trip: ({})
    property string destName: ""
    property var day: Gara.today()
    property bool showPrice: false
    property bool backEnabled: true

    signal backRequested()

    spacing: 12

    Components.BackButton {
        color: Theme.textPrimary
        enabled: root.backEnabled
        onClicked: root.backRequested()
    }

    ColumnLayout {
        spacing: 0
        Layout.fillWidth: true

        Label {
            text: (root.trip.ora_plecare || "") + " · " + root.destName
            font.pixelSize: 19 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Label {
            text: (Gara.boardingText(root.trip) || Gara.placeName(Gara.routeName(root.trip.denumire)))
                  + (root.showPrice ? " · " + Gara.money(root.trip.pret) : "")
            font.pixelSize: 13 * Theme.fontScale
            color: Theme.textSecondary
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Label {
            visible: Gara.daysFromToday(root.day) !== 0
            text: Gara.dayLabel(root.day)
            font.pixelSize: 13 * Theme.fontScale
            font.bold: true
            color: Theme.primary
            Layout.fillWidth: true
        }
    }
}
