import QtQuick
import Quickshell
import "../singletons"

// Sound sheet (opened from Controls, like Wi-Fi / Bluetooth): output + input device, mic mute, per-app volume.
Item {
    id: root

    component Round: Rectangle {
        property string glyph
        property bool on: false
        signal clicked()
        width: 26; height: 26; radius: 13
        color: on ? Theme.accent : rma.containsMouse ? Theme.cardHover : Theme.card
        Behavior on color { ColorAnimation { duration: 140 } }
        Text { anchors.centerIn: parent; text: parent.glyph; color: parent.on ? Theme.accentText : Theme.fg; font.family: Theme.icons; font.pixelSize: 10 }
        MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }
    component Section: Text {
        width: parent.width; height: 20; verticalAlignment: Text.AlignBottom
        color: Theme.dim; font.family: Theme.mono; font.pixelSize: 9; font.letterSpacing: 1.5
    }
    // one device: dot + name, click makes it the default
    component Device: Item {
        id: dv
        property var node: null
        property bool current: false
        property string glyph: ""
        signal picked()
        width: parent.width; height: 30
        Rectangle {
            anchors { fill: parent; topMargin: 1; bottomMargin: 1 }
            radius: 10; color: dma.containsMouse ? Theme.card : "transparent"
            Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: dv.glyph; color: dv.current ? Theme.accent : Theme.dim; font.family: Theme.icons; font.pixelSize: 11 }
            Text { anchors { left: parent.left; leftMargin: 32; right: tick.left; rightMargin: 8; verticalCenter: parent.verticalCenter } elide: Text.ElideRight
                text: Audio.name(dv.node); color: dv.current ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: 12; font.weight: dv.current ? Font.Medium : Font.Normal }
            Text { id: tick; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } visible: dv.current; text: ""; color: Theme.accent; font.family: Theme.icons; font.pixelSize: 10 }
        }
        MouseArea { id: dma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dv.picked() }
    }
    // one app stream: name + thin volume bar (drag), click the name to mute
    component Stream: Item {
        id: st
        property var node: null
        readonly property real vol: node && node.audio ? node.audio.volume : 0
        readonly property bool muted: node && node.audio ? node.audio.muted : false
        width: parent.width; height: 30
        Text { id: nm; x: 10; width: 150; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
            text: Audio.appName(st.node); color: st.muted ? Theme.dim : Theme.fg; font.family: Theme.font; font.pixelSize: 12
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (st.node && st.node.audio) st.node.audio.muted = !st.node.audio.muted } }
        Item { id: track; anchors { left: nm.right; leftMargin: 12; right: pct.left; rightMargin: 10 } height: parent.height
            Rectangle { anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter } height: sma.pressed ? 10 : 6; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.14); clip: true
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Rectangle { height: parent.height; radius: height / 2; color: st.muted ? Theme.dim : Theme.fg; width: Math.max(height, parent.width * Math.max(0, Math.min(1, st.vol))) } }
            MouseArea { id: sma; anchors.fill: parent
                function put(x) { if (st.node && st.node.audio) { st.node.audio.muted = false; st.node.audio.volume = Math.max(0, Math.min(1, x / track.width)); } }
                onPressed: m => put(m.x)
                onPositionChanged: m => { if (pressed) put(m.x); } } }
        Text { id: pct; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 26; horizontalAlignment: Text.AlignRight
            text: st.muted ? "off" : Math.round(st.vol * 100); color: Theme.dim; font.family: Theme.mono; font.pixelSize: 10 }
    }

    Item {
        id: head
        width: parent.width; height: 26
        Round { glyph: ""; onClicked: Ui.sheet = "" }
        Text { x: 36; anchors.verticalCenter: parent.verticalCenter; text: "Sound"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
        Text { anchors { right: mic.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: Audio.micMuted ? "Mic muted" : "Mic on"; color: Audio.micMuted ? Theme.danger : Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
        Round { id: mic; anchors.right: spk.left; anchors.rightMargin: 8; glyph: Audio.micMuted ? "" : ""; on: !Audio.micMuted; onClicked: Audio.toggleMic() }
        Round { id: spk; anchors.right: parent.right; glyph: Audio.muted ? "" : ""; on: !Audio.muted; onClicked: Audio.toggleMute() }
    }

    Flickable {
        id: flick
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 4; bottom: parent.bottom }
        clip: true
        contentHeight: col.height
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            width: flick.width
            Section { text: "OUTPUT" }
            Repeater {
                model: Audio.sinks
                Device { required property var modelData; node: modelData; current: modelData === Audio.sink
                    glyph: /blue|bluez/i.test(modelData.name) ? "" : /hdmi|displayport/i.test(modelData.name) ? "" : ""
                    onPicked: Audio.setSink(modelData) }
            }
            Section { text: "INPUT"; visible: Audio.sources.length > 0 }
            Repeater {
                model: Audio.sources
                Device { required property var modelData; node: modelData; current: modelData === Audio.source
                    glyph: /blue|bluez/i.test(modelData.name) ? "" : ""
                    onPicked: Audio.setSource(modelData) }
            }
            Section { text: "APPS"; visible: Audio.streams.length > 0 }
            Repeater {
                model: Audio.streams
                Stream { required property var modelData; node: modelData }
            }
        }
    }
}
