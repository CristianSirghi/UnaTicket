import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../../theme"
import "../buttons"

// Schema locurilor: scaunele în rânduri 2 + culoar + 2, iar dacă la sfârșit rămâne un singur
// loc, ultimul rând are 5 (locul din mijloc stă pe culoar, ca la banca din spate).
// Baza nu are schema reală a autobuzelor (T0MARCA_PLACES e gol), deci așezarea e cea obișnuită.
// Locurile în picioare nu au rând: stau dedesubt, ca pastile.
Column {
    id: root

    // [{ loc, liber, vandabil, in_picioare, rezervat }] — toate locurile autobuzului, în ordine
    property var seats: []
    property var selected: []

    signal toggled(int loc)

    readonly property real gap: 8
    // scaunul crește cu lățimea, dar nu peste 58 (pe 720 px încap ~4 coloane mari)
    readonly property real seatSize: Math.min(58 * Theme.fontScale, (width - root.gap * 4) / 4.7)
    readonly property real aisle: root.seatSize * 0.7

    readonly property var seated: root.seats.filter(function (s) { return !s.in_picioare })
    readonly property var standing: root.seats.filter(function (s) { return s.in_picioare })

    // rânduri de câte 5 celule: [stânga, stânga, culoar, dreapta, dreapta]; culoarul e null
    readonly property var rows: {
        var list = root.seated
        var out = []
        var n = list.length
        var i = 0
        var lastFive = n >= 5 && n % 4 === 1
        while (i < n) {
            if (lastFive && n - i === 5) {
                out.push(list.slice(i, i + 5))
                break
            }
            var r = list.slice(i, i + 4)
            out.push([r[0] || null, r[1] || null, null, r[2] || null, r[3] || null])
            i += 4
        }
        return out
    }

    function isFree(s) {
        return s.liber === true && s.vandabil !== false
    }

    spacing: root.gap

    Repeater {
        model: root.rows

        Row {
            id: seatRow

            readonly property var cells: modelData

            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.gap

            Repeater {
                model: 5

                Item {
                    readonly property var seat: seatRow.cells[index]

                    width: index === 2 ? root.aisle : root.seatSize
                    height: root.seatSize * 0.86

                    SeatButton {
                        anchors.fill: parent
                        visible: parent.seat !== null && parent.seat !== undefined
                        number: visible ? parent.seat.loc : 0
                        free: visible && root.isFree(parent.seat)
                        chosen: visible && root.selected.indexOf(parent.seat.loc) >= 0
                        reserved: visible && parent.seat.rezervat === true
                        onClicked: root.toggled(parent.seat.loc)
                    }
                }
            }
        }
    }

    Label {
        visible: root.standing.length > 0
        width: parent.width
        topPadding: root.seated.length > 0 ? 8 : 0
        text: qsTr("Standing")
        font.pixelSize: 13 * Theme.fontScale
        font.bold: true
        color: Theme.textSecondary
    }

    Flow {
        visible: root.standing.length > 0
        width: parent.width
        spacing: 6

        Repeater {
            model: root.standing

            SeatButton {
                width: root.seatSize * 0.8
                height: root.seatSize * 0.62
                number: modelData.loc
                free: root.isFree(modelData)
                chosen: root.selected.indexOf(modelData.loc) >= 0
                reserved: modelData.rezervat === true
                onClicked: root.toggled(modelData.loc)
            }
        }
    }
}
