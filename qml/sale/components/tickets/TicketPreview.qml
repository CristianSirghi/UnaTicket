import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../../theme"
import "../../Gara.js" as Gara

// Textul unui bilet, cum iese pe hârtie, pe un card alb. Blocul întreg stă la mijloc;
// rândurile rămân aliniate la stânga între ele (centrarea fiecărui rând ar strica coloanele).
Rectangle {
    id: root

    // textul biletului din bază (CECU), cu TAB-uri
    property string ticketText: ""
    // lățimea pe care o va primi cardul, dată de pagină: înălțimea cardului depinde de fit,
    // iar lățimea lui proprie o pune layout-ul abia în trecerea lui (altfel binding loop)
    property real availableWidth: width

    // Un bilet cu rânduri mai late decât cardul se micșorează întreg, cât să încapă
    // (mărimea fontului merge doar din pixel în pixel).
    readonly property real fit: Math.max(0.1, Math.min(1,
        (root.availableWidth - 24) / Math.max(1, preview.implicitWidth)))

    implicitHeight: preview.implicitHeight * root.fit + 24
    radius: 10
    color: "white"
    border.color: Theme.border

    Label {
        id: preview

        anchors.top: parent.top
        anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        scale: root.fit
        transformOrigin: Item.Top
        text: Gara.ticketPreview(root.ticketText)
        // biletul e aranjat pe coloane: font cu lățime fixă
        // (pe Android nu există Courier New, ar cădea pe unul proporțional)
        font.family: Qt.platform.os === "android" ? "Droid Sans Mono" : "Courier New"
        font.pixelSize: 12
        color: "black"
        wrapMode: Text.NoWrap
    }
}
