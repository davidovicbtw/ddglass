import QtQuick
import "../singletons"

// Power menu, Apple style: a row of round glass buttons that pop in one after another. ←/→ or 1-5 choose,
// Enter or a click runs it, Esc closes. The selected button grows and lights up, its name appears below.
Item {
    id: root
    focus: true
    readonly property var items: [
        { t: "Lock", g: "", c: "lock" },
        { t: "Sleep", g: "", c: "systemctl suspend" },
        { t: "Log out", g: "", c: "hyprctl dispatch 'hl.dsp.exit()' || hyprctl dispatch exit" },
        { t: "Restart", g: "", c: "systemctl reboot" },
        { t: "Shut down", g: "", c: "systemctl poweroff", danger: true }
    ]
    function run(m) { Ui.close(); if (m.c === "lock") Sys.lock(); else Sys.run(m.c); }

    Component.onCompleted: forceActiveFocus()
    onVisibleChanged: if (visible) forceActiveFocus()
    Keys.onEscapePressed: Ui.close()
    Keys.onPressed: ev => {
        const k = ev.key;
        if (k === Qt.Key_Left || k === Qt.Key_Up || k === Qt.Key_Backtab || k === Qt.Key_K || k === Qt.Key_H) Ui.powerSel = Math.max(0, Ui.powerSel - 1);
        else if (k === Qt.Key_Right || k === Qt.Key_Down || k === Qt.Key_Tab || k === Qt.Key_J || k === Qt.Key_L) Ui.powerSel = Math.min(4, Ui.powerSel + 1);
        else if (k >= Qt.Key_1 && k <= Qt.Key_5) root.run(items[k - Qt.Key_1]);
        else if ((k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) && !ev.isAutoRepeat) root.run(items[Ui.powerSel]);
        else return;
        ev.accepted = true;
    }

    Row {
        id: row
        anchors.horizontalCenter: parent.horizontalCenter
        y: 6
        spacing: 14
        Repeater {
            model: root.items
            Item {
                id: b
                required property int index
                required property var modelData
                readonly property bool sel: Ui.powerSel === index
                property real k: 0                       // entrance 0 -> 1, staggered
                width: 56; height: 78
                opacity: Math.min(1, k * 1.6)
                transform: Translate { y: (1 - b.k) * 14 }
                Component.onCompleted: enter.start()
                SequentialAnimation { id: enter
                    PauseAnimation { duration: 110 + b.index * 45 }
                    NumberAnimation { target: b; property: "k"; from: 0; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }

                Rectangle {
                    id: disc
                    width: 56; height: 56; radius: 28
                    scale: (0.55 + 0.45 * b.k) * (ma.pressed ? 0.9 : b.sel ? 1.14 : 1)
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.2 } enabled: Config.animations }
                    color: b.sel ? (b.modelData.danger ? Theme.danger : "#ffffff") : Qt.rgba(1, 1, 1, 0.1)
                    Behavior on color { ColorAnimation { duration: 180 } }
                    Text {
                        anchors.centerIn: parent
                        text: b.modelData.g
                        color: b.sel ? (b.modelData.danger ? "#ffffff" : "#000000") : (b.modelData.danger ? Theme.danger : Theme.fg)
                        Behavior on color { ColorAnimation { duration: 180 } }
                        font.family: Theme.icons; font.pixelSize: 19
                    }
                }
                Text {
                    anchors { horizontalCenter: parent.horizontalCenter; top: disc.bottom; topMargin: 8 }
                    text: b.modelData.t
                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Medium
                    opacity: b.sel ? 0.95 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onPositionChanged: Ui.powerSel = b.index
                    onEntered: Ui.powerSel = b.index
                    onClicked: root.run(b.modelData) }
            }
        }
    }
}
