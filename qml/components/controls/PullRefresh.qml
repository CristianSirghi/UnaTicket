import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../theme"

// „Trage în jos ca să actualizezi”, ca în Android: lista stă pe loc, de sus coboară un cerc cu
// săgeată care se învârte după cât tragi. Eliberat după destul drum, cere `refresh()`; cât `busy`
// e adevărat, dar cel puțin o tură întreagă, cercul stă jos și se rotește. Se pune peste listă
// (anchors.fill pe același loc) și primește lista în `target`. `say()` arată scurt un mesaj sub
// cerc (eroare, loc pierdut).
Item {
    id: root

    property Flickable target
    property bool busy: false
    readonly property real threshold: 64
    // cât e trasă lista peste capăt; lista nu se mișcă (StopAtBounds), dar drumul se măsoară
    readonly property real pull: root.target ? Math.max(0, -root.target.verticalOvershoot) : 0
    property bool armed: false
    // degetul ține lista. După eliberare, `pull` mai scade singur câteva clipe (lista se întoarce
    // la capăt); cercul nu-l mai ascultă, altfel ar sări și săgeata s-ar învârti înapoi în goană
    property bool held: false
    // unghiul săgeții la ultima mișcare a degetului; de aici pornește rotirea
    property real angle: 0
    readonly property bool spinning: root.busy || turnTimer.running

    signal refresh()

    function say(text, danger) {
        note.text = text
        note.danger = !!danger
        // un mesaj lung stă cât să poată fi citit
        noteTimer.interval = Math.max(3500, text.length * 90)
        noteTimer.restart()
    }

    clip: true

    onTargetChanged: {
        if (!root.target)
            return
        root.target.boundsBehavior = Flickable.DragOverBounds
        root.target.boundsMovement = Flickable.StopAtBounds
    }

    onPullChanged: {
        if (!root.held)
            return
        root.armed = root.pull >= root.threshold
        root.angle = circle.drop(root.pull) / root.threshold * 270
    }

    // serverul răspunde adesea în 0,2 s: fără asta cercul doar ar clipi
    onBusyChanged: {
        if (root.busy)
            turnTimer.restart()
    }

    Connections {
        target: root.target

        function onDraggingChanged() {
            if (root.target.dragging) {
                if (root.spinning)
                    return
                slide.enabled = false
                spinner.rotation = 0
                root.held = true
                return
            }
            // întâi animația, apoi schimbarea poziției: cercul pleacă lin de unde l-a lăsat degetul
            slide.enabled = true
            if (root.armed)
                root.refresh()
            root.armed = false
            root.held = false
        }
    }

    Rectangle {
        id: circle

        // cât coboară cercul pentru cât s-a tras; de la un loc în jos nu mai merge
        function drop(pull) {
            return Math.min(pull, root.threshold * 1.3)
        }

        anchors.horizontalCenter: parent.horizontalCenter
        width: 40
        height: 40
        radius: 20
        color: Theme.primary
        visible: y > -height
        y: root.spinning ? 14 : (root.held ? circle.drop(root.pull) : 0) - height
        opacity: root.spinning || root.armed ? 1 : Math.min(1, 0.3 + (y + height) / root.threshold)

        // revine sus lin după eliberare; cât tragi, urmează degetul fără întârziere
        Behavior on y {
            id: slide

            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        // săgeata urmează degetul; cât se încarcă, se rotește tot cercul interior
        Item {
            id: spinner

            anchors.centerIn: parent
            width: 22
            height: 22

            Image {
                anchors.fill: parent
                source: "qrc:/icons/refresh_white.png"
                sourceSize.width: 44
                sourceSize.height: 44
                smooth: true
                rotation: root.angle
            }
        }

        RotationAnimator {
            target: spinner
            running: root.spinning
            from: 0
            to: 360
            duration: turnTimer.interval
            loops: Animation.Infinite
        }
    }

    Rectangle {
        id: note

        property alias text: noteLabel.text
        property bool danger: false

        anchors.horizontalCenter: parent.horizontalCenter
        y: 62
        width: Math.min(noteLabel.implicitWidth + 28, root.width - 24)
        height: noteLabel.implicitHeight + 16
        radius: height / 2
        color: Theme.surface
        border.color: note.danger ? Theme.danger : Theme.border
        opacity: noteTimer.running ? 1 : 0
        visible: opacity > 0

        Behavior on opacity { NumberAnimation { duration: 200 } }

        Label {
            id: noteLabel

            anchors.centerIn: parent
            width: parent.width - 28
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: 13 * Theme.fontScale
            color: note.danger ? Theme.danger : Theme.textPrimary
        }
    }

    // o tură întreagă a cercului
    Timer {
        id: turnTimer

        interval: 800
    }

    Timer {
        id: noteTimer

        interval: 3500
    }
}
