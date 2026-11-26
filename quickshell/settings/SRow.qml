import QtQuick
import "../singletons"
import "Util.js" as U

// One setting: label + hint + default on the left, control on the right, reset arrow at the far right.
Item {
    id: r
    property var it: ({})
    property var val
    signal edited(var v)
    signal resetRequested()
    readonly property bool dirty: String(val) !== String(it.default)
    readonly property real lo: it.min !== undefined ? it.min : 0
    readonly property real hi: it.max !== undefined ? it.max : 1
    readonly property bool slider: it.type === "int" || it.type === "float"
    height: Math.max(46, it.type === "choice" ? flow.height + 18 : 46)

    Column {
        x: 2; y: 7; width: r.width * 0.42
        spacing: 1
        Row {
            spacing: 7
            Text { text: r.it.label; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium }
            Rectangle { visible: !!r.it.cost && r.it.scope !== "shell"; anchors.verticalCenter: parent.verticalCenter
                width: costT.width + 10; height: 14; radius: 7; color: Qt.rgba(1, 1, 1, 0.07)
                Text { id: costT; anchors.centerIn: parent; text: r.it.cost || ""; color: U.costColor(r.it.cost); font.family: Theme.mono; font.pixelSize: 8 } }
        }
        Text { width: parent.width; elide: Text.ElideRight; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            text: (r.it.hint ? r.it.hint + "  ·  " : "") + "default " + U.fmt(r.it, r.it.default) }
    }

    Item {
        id: ctl
        x: r.width * 0.45; width: r.width * 0.55 - 26; height: parent.height

        // ---- switch
        Rectangle {
            visible: r.it.type === "bool"
            anchors.verticalCenter: parent.verticalCenter; x: ctl.width - width
            width: 40; height: 22; radius: 11; color: r.val === true ? Theme.accent : Theme.faint
            Behavior on color { ColorAnimation { duration: 140 } }
            Rectangle { y: 3; x: r.val === true ? 21 : 3; width: 16; height: 16; radius: 8; color: r.val === true ? Theme.accentText : Theme.fg
                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: r.edited(!(r.val === true)) }
        }

        // ---- slider
        Item {
            id: sl
            visible: r.slider
            anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 28
            readonly property real frac: r.slider && r.hi > r.lo ? Math.max(0, Math.min(1, (Number(r.val) - r.lo) / (r.hi - r.lo))) : 0
            Item { id: track; width: parent.width - 52; height: parent.height
                Rectangle { anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    height: tma.pressed ? 10 : 6; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.14); clip: true
                    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Rectangle { height: parent.height; radius: height / 2; color: Theme.fg; width: Math.max(height, parent.width * sl.frac) } }
                MouseArea { id: tma; anchors.fill: parent
                    function put(x) {
                        const f = Math.max(0, Math.min(1, x / track.width));
                        let v = r.lo + f * (r.hi - r.lo);
                        const st = r.it.step || 1;
                        v = Math.round(v / st) * st;
                        v = Math.max(r.lo, Math.min(r.hi, v));
                        r.edited(r.it.type === "int" ? Math.round(v) : Number(v.toFixed(4)));
                    }
                    onPressed: m => put(m.x)
                    onPositionChanged: m => { if (pressed) put(m.x); } } }
            Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 46; horizontalAlignment: Text.AlignRight
                text: U.fmt(r.it, r.val); color: Theme.fg; font.family: Theme.mono; font.pixelSize: 11 }
        }

        // ---- choice chips
        Flow {
            id: flow
            visible: r.it.type === "choice"
            anchors.verticalCenter: parent.verticalCenter; x: Math.max(0, ctl.width - childrenRect.width); width: ctl.width; spacing: 5
            layoutDirection: Qt.RightToLeft
            Repeater {
                model: r.it.choices || []
                Rectangle {
                    required property string modelData
                    width: ct.width + 20; height: 24; radius: 12
                    color: r.val === modelData ? Theme.accent : cma.containsMouse ? Theme.cardHover : Theme.card
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Text { id: ct; anchors.centerIn: parent; text: modelData; color: r.val === modelData ? Theme.accentText : Theme.fg; font.family: Theme.font; font.pixelSize: 11 }
                    MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.edited(modelData) }
                }
            }
        }

        // ---- text
        Rectangle {
            visible: r.it.type === "str"
            anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 28; radius: 14; color: Theme.card
            TextInput {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                verticalAlignment: TextInput.AlignVCenter; clip: true
                color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; selectByMouse: true
                text: String(r.val === undefined ? "" : r.val)
                onEditingFinished: if (text !== String(r.val)) r.edited(text)
            }
        }

        // ---- colour: swatch + hex
        Row {
            visible: r.it.type === "color"
            anchors.verticalCenter: parent.verticalCenter; x: ctl.width - width; spacing: 8
            Rectangle { width: 24; height: 24; radius: 12; color: U.qc(r.val); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3) }
            Rectangle { width: 104; height: 28; radius: 14; color: Theme.card
                TextInput {
                    id: hex
                    anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
                    verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 9
                    color: U.validHex(text) ? Theme.fg : Theme.danger; font.family: Theme.mono; font.pixelSize: 11; selectByMouse: true
                    text: String(r.val === undefined ? "" : r.val)
                    onTextEdited: if (U.validHex(text)) r.edited(text.toLowerCase())
                    onEditingFinished: text = String(r.val)
                }
            }
        }
    }

    Text {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: ""; color: rma.containsMouse ? Theme.fg : Theme.dim; opacity: r.dirty ? 1 : 0.0; visible: opacity > 0
        font.family: Theme.icons; font.pixelSize: 11
        MouseArea { id: rma; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; enabled: r.dirty; cursorShape: Qt.PointingHandCursor; onClicked: r.resetRequested() }
    }
    Rectangle { anchors { bottom: parent.bottom; left: parent.left; right: parent.right } height: 1; color: Qt.rgba(1, 1, 1, 0.05) }
}
