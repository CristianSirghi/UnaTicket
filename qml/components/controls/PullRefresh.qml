import QtQuick 2.15
import QtQuick.Controls 2.15
import "../../theme"

// „Trage în jos ca să actualizezi”, ca în Android: lista stă pe loc, de sus coboară un cerc cu
// săgeată care se învârte după cât tragi. Eliberat după destul drum, cere `refresh()`; cât `busy`
// e adevărat, cercul stă jos și se rotește. Se pune peste listă (anchors.fill pe același loc) și
// primește lista în `target`. `say()` arată scurt un mesaj sub cerc (eroare, loc pierdut).
Item {
    id: root

    property Flickable target
    property bool busy: false
    readonly property real threshold: 64
    // cât e trasă lista peste capăt; lista nu se mișcă (StopAtBounds), dar drumul se măsoară
    readonly property real pull: root.target ? Math.max(0, -root.target.verticalOvershoot) : 0
    property bool armed: false

    signal refresh()

    function say(text, danger) {
        note.text = text
        note.danger = !!danger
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
        if (root.target && root.target.dragging)
            root.armed = root.pull >= root.threshold
    }

    Connections {
        target: root.target

        function onDraggingChanged() {
            if (root.target.dragging)
                return
            if (root.armed && !root.busy)
                root.refresh()
            root.armed = false
        }
    }

    Rectangle {
        id: circle

        readonly property bool shown: root.busy || root.pull > 0

        anchors.horizontalCenter: parent.horizontalCenter
        width: 40
        height: 40
        radius: 20
        color: Theme.primary
        visible: circle.shown || y > -height
        y: root.busy ? 14 : Math.min(root.pull, root.threshold * 1.3) - height
        opacity: root.busy || root.armed ? 1 : Math.min(1, 0.3 + root.pull / root.threshold)

        // revine sus lin după eliberare; cât tragi, urmează degetul fără întârziere
        Behavior on y {
            enabled: !root.target || !root.target.dragging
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
                rotation: root.busy ? 0 : root.pull / root.threshold * 270
            }
        }

        RotationAnimator {
            target: spinner
            running: root.busy
            from: 0
            to: 360
            duration: 800
            loops: Animation.Infinite
            onRunningChanged: {
                if (!running)
                    spinner.rotation = 0
            }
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

    Timer {
        id: noteTimer

        interval: 3500
    }
}
