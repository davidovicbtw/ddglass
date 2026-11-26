import QtQuick

// Padlock glyph; `ok` lifts and swings the shackle open.
Item {
    id: p
    property bool ok: false
    property bool failed: false
    property real size: 1
    property color c: failed ? "#ff6b5e" : "#ffffff"
    Behavior on c { ColorAnimation { duration: 200 } }
    width: 28 * size; height: 34 * size
    Rectangle {
        id: sk
        width: 16 * p.size; height: 24 * p.size; radius: width / 2
        x: (p.width - width) / 2; y: p.ok ? -4 * p.size : p.size
        color: "transparent"; border.width: 2.8 * p.size; border.color: p.c
        transform: Rotation { origin.x: sk.width - 1.4 * p.size; origin.y: sk.height; angle: p.ok ? -36 : 0
            Behavior on angle { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.8 } } }
        Behavior on y { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.8 } }
    }
    Rectangle { width: p.width; height: 20 * p.size; radius: 5 * p.size; y: p.height - height; color: p.c }
    Rectangle { width: 3.6 * p.size; height: 7 * p.size; radius: 1.8 * p.size; x: (p.width - width) / 2; y: p.height - 14 * p.size; color: "#000"; opacity: 0.5 }
}
