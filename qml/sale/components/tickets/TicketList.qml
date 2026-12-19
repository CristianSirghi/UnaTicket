import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../../theme"
import "../../Passengers.js" as Passengers

// Biletele vânzării pe un card: un rând pe loc, sau rândul strâns al grupului (Passengers.rows).
// Atingerea unui loc cere datele lui (seatClicked); atingerea grupului îl desface (groupClicked).
Rectangle {
    id: root

    property var passengers: []
    property var discounts: []
    property bool tripPassport: false
    property bool expanded: false
    // sumele din calcul, { loc: suma }; null cât timp nu sunt calculate
    property var seatSums: null

    signal seatClicked(var passenger)
    signal groupClicked()

    readonly property var rows: Passengers.rows(root.passengers, root.expanded, root.tripPassport)

    function priceOf(locs) {
        return root.seatSums ? Passengers.price(root.seatSums, locs) : ""
    }

    implicitHeight: column.implicitHeight
    radius: 12
    color: Theme.surface
    border.color: Theme.border

    Column {
        id: column

        width: parent.width

        Repeater {
            model: root.rows

            delegate: TicketRow {
                readonly property var p: modelData.group ? null : root.passengers[modelData.index]
                readonly property var info: p ? Passengers.detail(p, root.discounts, root.tripPassport) : null

                width: column.width
                last: index === root.rows.length - 1
                title: modelData.group ? qsTr("%n seat(s)", "", modelData.locs.length)
                                       : qsTr("Seat %1").arg(p.loc)
                detail: modelData.group ? qsTr("%1 · no discount").arg(modelData.locs.join(", ")) : info.text
                tone: modelData.group ? 0 : info.tone
                price: root.priceOf(modelData.group ? modelData.locs : [p.loc])
                onClicked: {
                    if (modelData.group)
                        root.groupClicked()
                    else
                        root.seatClicked(p)
                }
            }
        }
    }
}
