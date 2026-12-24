import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import "../../../theme"
import "../../../components/controls" as Components
import "../../Gara.js" as Gara

// O cursă în orarul pe 2 coloane: ora și prețul sus, de unde urcă pasagerul, ruta, apoi locurile.
// Ruta principală și secundarele ei au aceeași denumire și se deosebesc doar prin gara de
// urcare (și preț), de aceea urcarea e scrisă mai tare decât ruta.
// Prețul și ruta diferă de la o cursă la alta (în baza de test, 65 din 165 de destinații
// au prețuri diferite pe curse), de aceea stau pe fiecare plăcuță.
Rectangle {
    id: root

    // un element din răspunsul „curse” al PHP-ului
    property var trip: ({})
    // plecată sau trecută de limita de vânzare (o oră după orar)
    property bool departed: false
    // ora a trecut, dar dispecerul n-a marcat plecarea: se vinde, cu avertisment
    property bool late: false

    signal clicked()

    readonly property bool sellable: root.trip.vandabila === true && !root.departed
    readonly property var free: root.trip.locuri_libere

    function statusText() {
        if (root.trip.stare === "C")
            return qsTr("Suspended")
        if (root.trip.stare === "P" || root.departed)
            return qsTr("Departed")
        if (root.free !== null && root.free !== undefined && root.free <= 0)
            return qsTr("Full")
        if (!root.trip.vandabila)
            return qsTr("Not for sale")
        if (root.free === null || root.free === undefined)
            return root.late ? qsTr("Late") : ""
        // scurt: pe jumătate de ecran trebuie să încapă și numărul de locuri
        if (root.late)
            return qsTr("Late, free: %1").arg(root.free)
        return qsTr("%n seat(s)", "", root.free)
    }

    function statusColor() {
        if (!root.sellable)
            return Theme.textSecondary
        if (root.late)
            return Theme.warning
        return root.free !== null && root.free !== undefined && root.free <= 5
               ? Theme.warning : Theme.success
    }

    // înălțimea o dă orarul (celula GridView); fără implicitHeight din conținut,
    // care cu ruta pe două rânduri făcea buclă de binding
    radius: 12
    color: Theme.surface
    border.color: Theme.border
    opacity: root.sellable ? 1 : 0.5

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 11
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 3

        RowLayout {
            spacing: 6
            Layout.fillWidth: true

            Label {
                text: root.trip.ora_plecare || ""
                font.pixelSize: 21 * Theme.fontScale
                font.bold: true
                color: Theme.textPrimary
            }

            Item { Layout.fillWidth: true }

            Label {
                text: root.trip.pret !== null && root.trip.pret !== undefined
                      ? Number(root.trip.pret).toFixed(2) : ""
                font.pixelSize: 15 * Theme.fontScale
                font.bold: true
                color: Theme.textPrimary
            }
        }

        Label {
            visible: text !== ""
            text: Gara.boardingText(root.trip)
            font.pixelSize: 13 * Theme.fontScale
            font.bold: true
            color: Theme.textPrimary
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Label {
            text: Gara.placeName(Gara.routeName(root.trip.denumire))
            font.pixelSize: 12 * Theme.fontScale
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        RowLayout {
            spacing: 6
            Layout.fillWidth: true
            Layout.topMargin: 2

            Label {
                text: root.statusText()
                font.pixelSize: 12 * Theme.fontScale
                font.bold: root.sellable
                color: root.statusColor()
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Label {
                visible: root.trip.pasaport === true
                text: qsTr("passport")
                font.pixelSize: 10 * Theme.fontScale
                color: Theme.warning
            }
        }
    }

    Components.TouchArea {
        anchors.fill: parent
        enabled: root.sellable
        onClicked: root.clicked()
    }
}
