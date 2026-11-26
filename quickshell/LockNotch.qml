import QtQuick
import QtQuick.Shapes
import Quickshell.Services.Mpris
import "singletons"

// Design 1, "notch": stays a normal small notch (padlock + clock) until you start typing, then grows into
// a card with the big clock and the password dots. On unlock the card gives way to the Face ID sequence.
LockCore {
    id: core
    readonly property bool expanded: (core.typing || core.failed) && !core.ok
    readonly property bool facing: core.phase === "face" || core.phase === "out"
    keepUi: true
    // after the Face ID the card shrinks back to the real notch (same size and place as the island's idle notch)
    readonly property bool landing: core.phase === "out"
    readonly property bool playing: !!Mpris.players.values.find(x => x.isPlaying)
    property real vh: landing ? Config.idleHeight : facing ? 96 : expanded ? 176 : Config.idleHeight
    property real vw: landing ? (playing ? Config.idleWidth + 64 : Config.idleWidth) : facing ? 200 : expanded ? 320 : 176
    // Apple feel: the card springs open with a small overshoot, folds back calmly
    readonly property bool grow: expanded || facing
    Behavior on vh { NumberAnimation { duration: core.grow && !core.landing ? 520 : 340; easing.type: core.grow && !core.landing ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 0.8 } }
    Behavior on vw { NumberAnimation { duration: core.grow && !core.landing ? 480 : 340; easing.type: core.grow && !core.landing ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 0.8 } }

    Shape {
        x: card.x - 14; y: 0; width: 14; height: 14
        preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: "#000"; strokeColor: "transparent"; startX: 0; startY: 0
            PathLine { x: 14; y: 0 } PathLine { x: 14; y: 14 }
            PathArc { x: 0; y: 0; radiusX: 14; radiusY: 14; direction: PathArc.Counterclockwise } }
    }
    Shape {
        x: card.x + card.width; y: 0; width: 14; height: 14
        preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: "#000"; strokeColor: "transparent"; startX: 14; startY: 0
            PathLine { x: 0; y: 0 } PathLine { x: 0; y: 14 }
            PathArc { x: 14; y: 0; radiusX: 14; radiusY: 14; direction: PathArc.Clockwise } }
    }
    Rectangle {
        id: card
        width: core.vw; height: core.vh + 30
        x: (core.width - width) / 2; y: -30
        radius: Math.min(34, core.vh / 2); color: "#000"
        clip: true
        Rectangle { width: parent.width; height: parent.radius + 30; color: "#000" }   // flat top, glued to the edge
        transform: Translate { id: sh }

        // small notch: padlock + clock
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 30 + (Config.idleHeight - height) / 2
            spacing: 9
            opacity: core.expanded || core.facing ? 0 : 1
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Padlock { size: 0.42; failed: core.failed; anchors.verticalCenter: parent.verticalCenter }
            Text { anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatTime(core.now, Config.clock24 ? "HH:mm" : "h:mm"); color: Theme.fg
                font.family: Theme.mono; font.pixelSize: 12 }
        }

        // grown card: padlock, big clock, dots
        Item {
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 30 }
            height: 176
            opacity: core.expanded ? 1 : 0
            visible: opacity > 0.01
            transformOrigin: Item.Top
            scale: 0.9 + 0.1 * opacity
            Behavior on opacity { NumberAnimation { duration: core.expanded ? 320 : 120; easing.type: Easing.OutCubic } }
            Padlock { id: lk; failed: core.failed; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 18 } }
            Text {
                id: clk
                anchors { horizontalCenter: parent.horizontalCenter; top: lk.bottom; topMargin: 6 }
                text: Qt.formatTime(core.now, Config.clock24 ? "HH:mm" : "h:mm"); color: "white"
                font.family: Theme.font; font.pixelSize: 58; font.weight: Font.Light; font.letterSpacing: -2
            }
            Status { core: core; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 18 } }
        }

        // the island's own clock, so nothing pops in when the real notch takes over
        Text {
            x: (parent.width - width) / 2; y: 30 + (Config.idleHeight - height) / 2
            opacity: core.landing ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 220 } }
            text: Qt.formatTime(core.now, Config.clock24 ? (Config.seconds ? "HH:mm:ss" : "HH:mm") : (Config.seconds ? "h:mm:ss AP" : "h:mm AP"))
            color: Theme.fg
            font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }

        FaceId {
            anchors.centerIn: parent; anchors.verticalCenterOffset: 15
            sc: 1.0; showFace: false; t: core.faceT
            opacity: core.phase === "face" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
        }
    }
    Connections { target: core; function onShaken() { shk.restart(); } }
    SequentialAnimation { id: shk
        NumberAnimation { target: sh; property: "x"; to: -14; duration: 70; easing.type: Easing.OutQuad }
        NumberAnimation { target: sh; property: "x"; to: 11; duration: 100; easing.type: Easing.InOutQuad }
        NumberAnimation { target: sh; property: "x"; to: -6; duration: 100; easing.type: Easing.InOutQuad }
        NumberAnimation { target: sh; property: "x"; to: 2; duration: 90; easing.type: Easing.InOutQuad }
        NumberAnimation { target: sh; property: "x"; to: 0; duration: 80; easing.type: Easing.OutQuad } }
    Hint { core: core }
}
