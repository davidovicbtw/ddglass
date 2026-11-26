import QtQuick
import "singletons"

// Animated Jarvis state mark: pulsing dot (listening/thinking/muted) or moving bars (speaking).
Item {
    id: m
    property real unit: 1
    implicitWidth: 22 * unit; implicitHeight: 14 * unit
    Rectangle {
        id: dot
        visible: Jarvis.state !== "SPEAKING"
        width: 8 * m.unit; height: width; radius: width / 2; anchors.centerIn: parent; color: Jarvis.tint
        Behavior on color { ColorAnimation { duration: 200 } }
        Rectangle { anchors.centerIn: parent; width: parent.width * 2.2; height: width; radius: width / 2; color: "transparent"; border.width: 1; border.color: Jarvis.tint; opacity: 0.0
            visible: Jarvis.state === "LISTENING"
            SequentialAnimation on opacity { running: parent.visible; loops: Animation.Infinite
                NumberAnimation { from: 0.7; to: 0; duration: 1300; easing.type: Easing.OutCubic } }
            SequentialAnimation on scale { running: parent.visible; loops: Animation.Infinite
                NumberAnimation { from: 0.6; to: 1.3; duration: 1300; easing.type: Easing.OutCubic } } }
        SequentialAnimation on opacity { running: dot.visible && Jarvis.state !== "MUTED"; loops: Animation.Infinite
            NumberAnimation { from: 1; to: 0.4; duration: Jarvis.state === "THINKING" ? 380 : 900; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: Jarvis.state === "THINKING" ? 380 : 900; easing.type: Easing.InOutSine } }
    }
    Row {
        visible: Jarvis.state === "SPEAKING"
        anchors.centerIn: parent; spacing: 2.5 * m.unit
        Repeater {
            model: 5
            Rectangle {
                required property int index
                width: 2.6 * m.unit; radius: width / 2; anchors.verticalCenter: parent.verticalCenter; color: Jarvis.tint
                height: 4 * m.unit
                SequentialAnimation on height { running: Jarvis.state === "SPEAKING"; loops: Animation.Infinite
                    NumberAnimation { from: 4 * m.unit; to: 13 * m.unit; duration: 240 + index * 65; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 4 * m.unit; duration: 240 + index * 65; easing.type: Easing.InOutSine } }
            }
        }
    }
}
