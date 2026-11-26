import QtQuick
import "singletons"

// "Locked" / "Try again" line that turns into password dots while typing.
Item {
    id: s
    required property var core
    height: 24
    Text {
        anchors.centerIn: parent
        visible: s.core.password.length === 0 && !s.core.busy
        text: s.core.failed ? (s.core.tries > 1 ? "Try again  ·  " + s.core.tries : "Try again") : (Config.lockMessage !== "" ? Config.lockMessage : "Locked")
        color: s.core.failed ? Theme.danger : Theme.dim
        font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Medium
    }
    Row {
        anchors.centerIn: parent
        spacing: Math.max(4, 11 - Math.max(0, s.core.password.length - 12) * 0.6)
        opacity: s.core.busy ? 0.4 : 1
        Behavior on opacity { NumberAnimation { duration: 150 } }
        Repeater {
            model: Math.min(s.core.password.length, 18)
            Rectangle { width: 9; height: 9; radius: 4.5; color: "white"; opacity: 0; scale: 0.2
                Component.onCompleted: { opacity = 1; scale = 1; }
                Behavior on opacity { NumberAnimation { duration: 140 } }
                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.6 } } }
        }
    }
}
