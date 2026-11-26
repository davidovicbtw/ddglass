import QtQuick
import QtQuick.Effects
import "singletons"

// Lock design "glass" (lockStyle=glass): iOS 26 style. Huge translucent glass digits, only the clock (+ password dots while typing). The session-lock surface is not a layer surface, so HyprGlass cannot glass it;
// the glass is drawn here (lens-refracted digits with a lit rim) over the blurred wallpaper.
LockCore {
    id: core
    quick: true
    readonly property real cs: Math.min(core.height * 0.34, core.width * 0.22)   // clock pixel size

    // ---- glass clock (look values: Settings -> Lock clock)
    GlassClock {
        id: clockBox
        anchors.horizontalCenter: parent.horizontalCenter
        y: core.height * (0.20 + Config.lockClockY)
        bgItem: core.bgBlurItem
        text: Qt.formatTime(core.now, Config.clock24 ? "HH:mm" : "h:mm")
        family: Theme.font
        pixelSize: core.cs * Config.lockClockSize
        stretch: Config.lockClockStretch
        weight: Config.lockClockWeight
        glass: Config.lockClockGlass
        refraction: Config.lockClockRefract
    }

    // ---- status line / password dots
    Item {
        id: statusBox
        anchors.horizontalCenter: parent.horizontalCenter
        y: clockBox.y + clockBox.height + core.height * 0.02
        width: 320; height: 40
        transform: Translate { id: sh }
        Status { id: dotsRow; core: core; anchors.centerIn: parent; width: 280
            opacity: core.typing || core.failed ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } } }
    }
    Connections { target: core; function onShaken() { shk.restart(); } }
    SequentialAnimation { id: shk
        NumberAnimation { target: sh; property: "x"; to: -14; duration: 70; easing.type: Easing.OutQuad }
        NumberAnimation { target: sh; property: "x"; to: 11; duration: 100; easing.type: Easing.InOutQuad }
        NumberAnimation { target: sh; property: "x"; to: -6; duration: 100; easing.type: Easing.InOutQuad }
        NumberAnimation { target: sh; property: "x"; to: 0; duration: 90; easing.type: Easing.OutQuad } }

}
