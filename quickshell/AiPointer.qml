import QtQuick
import Quickshell
import Quickshell.Wayland
import "singletons"

// A pulsing ring with a label drawn on the screen where the assistant points. Click-through.
PanelWindow {
    id: win
    visible: AiData.pointers.length > 0
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.namespace: "ddglass-aipointer"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Repeater {
        model: AiData.pointers
        Item {
            id: pt
            required property var modelData
            x: modelData.gx - (win.screen ? win.screen.x : 0); y: modelData.gy - (win.screen ? win.screen.y : 0)
            Rectangle {
                id: ring
                width: 70; height: 70; radius: 35; x: -35; y: -35
                color: Qt.rgba(1, 1, 1, 0.06); border.width: 3; border.color: Theme.accent
                SequentialAnimation on scale { running: true; loops: Animation.Infinite
                    NumberAnimation { from: 0.7; to: 1.15; duration: 650; easing.type: Easing.OutCubic }
                    NumberAnimation { to: 0.7; duration: 650; easing.type: Easing.InOutSine } }
                SequentialAnimation on opacity { running: true; loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 0.35; duration: 650 }
                    NumberAnimation { to: 1; duration: 650 } }
            }
            Rectangle {
                visible: pt.modelData.label !== ""
                x: -width / 2; y: 46; height: 28; width: lbl.implicitWidth + 24; radius: 14; color: Qt.rgba(0, 0, 0, 0.88)
                border.width: 1; border.color: Theme.accent
                Text { id: lbl; anchors.centerIn: parent; text: pt.modelData.label; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium }
            }
        }
    }
}
