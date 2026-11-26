import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Io
import "../singletons"

Item {
    id: root
    readonly property bool ownsWheel: Ui.sheet !== ""   // sheets scroll their own lists
    readonly property var bt: Bluetooth.defaultAdapter
    property bool modeOpen: false
    property bool confirmGame: false
    onModeOpenChanged: confirmGame = false
    readonly property var modes: [
        { id: "saver", t: "Power saver", g: "\uf06c" },
        { id: "balanced", t: "Balanced", g: "\uf24e" },
        { id: "performance", t: "Performance", g: "\uf135" },
        { id: "game", t: "Game", g: "\uf11b" }
    ]
    function modeActive(id) { return id === "game" ? Sys.game : (!Sys.game && Sys.profile === ({ saver: "power-saver", balanced: "balanced", performance: "performance" })[id]); }
    property bool always: false
    Process { id: alwaysGet; command: ["sh", "-c", "$HOME/.local/bin/ddalways status"]; stdout: StdioCollector { onStreamFinished: root.always = text.trim() === "on" } }
    Process { id: alwaysSet }
    function toggleAlways() { always = !always; alwaysSet.command = ["sh", "-c", "$HOME/.local/bin/ddalways " + (always ? "on" : "off")]; alwaysSet.running = true; }
    Component.onCompleted: { alwaysGet.running = true; Brightness.refresh(); Night.refresh(); Rec.sync(); }
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property date today: clk.date

    // rounded row: label left, state right; a small switch lights up when on, presses in like iOS
    component Line: Item {
        id: t
        property string label: ""
        property string value: ""
        property bool on: false
        signal clicked()
        width: parent.width; height: 38
        Rectangle {
            anchors { fill: parent; topMargin: 2; bottomMargin: 2 }
            radius: 12
            color: ma.pressed ? Qt.rgba(1, 1, 1, 0.16) : ma.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.05)
            scale: ma.pressed ? 0.97 : 1
            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2 } }
            Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4
                color: t.on ? Theme.accent : Qt.rgba(1, 1, 1, 0.2)
                Behavior on color { ColorAnimation { duration: 220 } } }
            Text { x: 26; anchors.verticalCenter: parent.verticalCenter; text: t.label; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
            Text { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: parent.width * 0.55; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
                text: t.value; color: t.on ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: 11 }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.clicked() }
    }
    // iOS control-centre slider: a fat pill that fills from the left and thickens while you drag
    component Slider: Item {
        id: sl
        property string label: ""
        property real value: 0
        signal moved(real v)
        width: parent.width; height: 28
        Text { width: 34; anchors.verticalCenter: parent.verticalCenter; text: sl.label; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; font.weight: Font.Medium }
        Item { id: track; x: 40; width: parent.width - 40 - 34; height: parent.height
            Rectangle {
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                height: tma.pressed ? 14 : tma.containsMouse ? 11 : 8; radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.14); clip: true
                Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                Rectangle { height: parent.height; radius: height / 2; color: Theme.fg
                    width: Math.max(height, parent.width * Math.max(0, Math.min(1, sl.value)))
                    Behavior on width { enabled: !tma.pressed; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } } }
            MouseArea { id: tma; anchors.fill: parent; hoverEnabled: true
                onPressed: m => sl.moved(m.x / track.width)
                onPositionChanged: m => { if (pressed) sl.moved(m.x / track.width); } } }
        Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(sl.value * 100); color: Theme.fg; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Medium }
    }

    // small square quick action: icon only, lit when on
    component Tile: Rectangle {
        id: tl
        property string glyph: ""
        property bool on: false
        property color onColor: Theme.accent
        property bool dimmed: false
        signal clicked()
        width: 36; height: 36; radius: 12
        color: on ? onColor : tlma.pressed ? Qt.rgba(1, 1, 1, 0.16) : tlma.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.05)
        Behavior on color { ColorAnimation { duration: 160 } }
        Text { anchors.centerIn: parent; text: tl.glyph; color: tl.on ? Theme.accentText : Theme.fg; opacity: tl.dimmed ? 0.35 : 1; font.family: Theme.icons; font.pixelSize: 13 }
        MouseArea { id: tlma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tl.clicked() }
    }

    // left: time, date, workspaces
    Item {
        id: left
        width: 210; height: parent.height
        Text {
            id: big
            y: -4
            text: Qt.formatTime(root.today, Config.clock24 ? "HH:mm" : "h:mm")
            color: Theme.fg; font.family: Theme.mono; font.pixelSize: 46; font.weight: Font.Light; font.letterSpacing: -2
        }
        Text {
            id: dateTxt
            x: 2; anchors.top: big.bottom; anchors.topMargin: 0
            text: Qt.formatDate(root.today, "ddd d MMM").toUpperCase()
            color: Theme.dim; font.family: Theme.mono; font.pixelSize: 11; font.letterSpacing: 1.5
        }
        Row {
            anchors { left: parent.left; leftMargin: 2; top: dateTxt.bottom; topMargin: 18 }
            spacing: 14
            Repeater {
                model: 5
                Item {
                    required property int index
                    readonly property int wid: index + 1
                    readonly property bool focused: !!Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === wid
                    readonly property bool used: !!Hyprland.workspaces.values.find(w => w.id === wid)
                    width: 10; height: 18
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.wid
                        color: parent.focused ? Theme.fg : parent.used ? Theme.dim : Qt.rgba(1, 1, 1, 0.22); font.family: Theme.mono; font.pixelSize: 12 }
                    Rectangle { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } height: 1; width: parent.focused ? 10 : 0; color: Theme.accent
                        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } }
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + parent.wid + "\" })") }
                }
            }
        }
    }

    // quick actions under the clock: sound sheet, screen recording, night light, eject
    Row {
        anchors { left: parent.left; bottom: sliders.top; bottomMargin: 10 }
        spacing: 7
        Tile { glyph: "\uf025"; onClicked: Ui.sheet = "audio" }
        Tile { glyph: Rec.active ? "\uf04d" : "\uf03d"; on: Rec.active; onColor: Theme.danger; onClicked: { Rec.toggle(); if (!Rec.active) Ui.close(); } }
        Tile { glyph: "\uf186"; on: Night.on; dimmed: !Night.available
            onClicked: { if (Night.available) Night.toggle(); else Notifs.push({ app: "Night light", summary: "hyprsunset is not installed", body: "sudo pacman -S hyprsunset" }); } }
        Tile { glyph: "\uf013"; onClicked: { Ui.close(); Quickshell.execDetached(["sh", "-c", "$HOME/.local/bin/ddglass settings"]); } }
        Tile { visible: Drives.list.length > 0; glyph: "\uf052"; on: Drives.mounted > 0
            onClicked: { const d = Drives.list.find(x => x.mount !== "") || Drives.list[0]; if (d) Drives.eject(d); } }
    }

    // right: plain list (Wi-Fi and Bluetooth open their own menu)
    Column {
        anchors { left: left.right; leftMargin: 24; right: parent.right; top: parent.top }
        Line { label: "Wi-Fi"; value: !Sys.wifi ? "off" : (Sys.ssid || "not connected"); on: Sys.wifi && Sys.ssid !== ""; onClicked: Ui.sheet = "wifi" }
        Line { label: "Bluetooth"; value: !root.bt ? "no adapter" : root.bt.enabled ? "on" : "off"; on: !!root.bt && root.bt.enabled; onClicked: Ui.sheet = "bluetooth" }
        Line { label: "Power"; on: Sys.charging
            value: (Sys.hasBattery ? Math.round(Sys.percent) + "%" + (Sys.charging ? " +" : "") + " · " : "") + (Sys.game ? "game" : ({ "power-saver": "saver", balanced: "balanced", performance: "turbo" })[Sys.profile] || "")
            onClicked: root.modeOpen = true }
        Line { label: "Always on"; value: root.always ? "no lock · min power" : "off"; on: root.always; onClicked: root.toggleAlways() }
        Line { label: "Focus"; value: Notifs.dnd ? "do not disturb" : "off"; on: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
    }

    Column {
        id: sliders
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        spacing: 2
        Slider { label: "VOL"; value: Audio.muted ? 0 : Audio.volume; onMoved: v => Audio.setVolume(v) }
        Slider { label: "BRI"; value: Brightness.value; onMoved: v => Brightness.set(v) }
    }

    // ---- power mode picker
    Item {
        anchors.fill: parent
        opacity: root.modeOpen ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Rectangle { anchors.fill: parent; color: Theme.bg }
        MouseArea { anchors.fill: parent }
        Item {
            id: mh
            width: parent.width; height: 26
            Rectangle { width: 26; height: 26; radius: 13; color: mbma.containsMouse ? Theme.cardHover : Theme.card
                Text { anchors.centerIn: parent; text: ""; color: Theme.fg; font.family: Theme.icons; font.pixelSize: 10 }
                MouseArea { id: mbma; anchors.fill: parent; hoverEnabled: true; onClicked: root.modeOpen = false } }
            Text { x: 36; anchors.verticalCenter: parent.verticalCenter; text: "Power mode"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
            Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Sys.hasBattery ? Math.round(Sys.percent) + "%" + (Sys.charging ? " · charging" : "") : "AC power"
                color: Theme.dim; font.family: Theme.mono; font.pixelSize: 10 }
        }
        Column {
            anchors { left: parent.left; right: parent.right; top: mh.bottom; topMargin: 8 }
            spacing: 4
            Repeater {
                model: root.modes
                Item {
                    id: mr
                    required property var modelData
                    readonly property bool active: root.modeActive(modelData.id)
                    readonly property bool asking: modelData.id === "game" && root.confirmGame
                    width: parent.width; height: 36
                    Rectangle { anchors.fill: parent; radius: 14; color: mr.active ? Theme.fg : (mma.containsMouse ? Theme.cardHover : Theme.card)
                        scale: mma.pressed ? 0.97 : 1
                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                        Behavior on color { ColorAnimation { duration: 140 } } }
                    MouseArea { id: mma; anchors.fill: parent; hoverEnabled: true; enabled: !mr.asking
                        onClicked: { if (mr.modelData.id === "game" && !mr.active) root.confirmGame = true; else { root.confirmGame = false; Sys.setMode(mr.modelData.id); } } }
                    Text { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 20; text: mr.modelData.g; color: mr.active ? Theme.accentText : Theme.fg; font.family: Theme.icons; font.pixelSize: 14 }
                    Text { x: 46; anchors.verticalCenter: parent.verticalCenter; visible: !mr.asking; text: mr.modelData.t; color: mr.active ? Theme.accentText : Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                    Text { visible: !mr.asking && Sys.hasBattery; anchors { right: parent.right; rightMargin: mr.active ? 38 : 16; verticalCenter: parent.verticalCenter }
                        text: "~" + Sys.fmtHours(Sys.hoursFor(mr.modelData.id)); color: mr.active ? Qt.rgba(0, 0, 0, 0.6) : Theme.dim; font.family: Theme.mono; font.pixelSize: 10 }
                    Text { visible: mr.active && !mr.asking; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: ""; color: Theme.accentText; font.family: Theme.icons; font.pixelSize: 11 }
                    Text { visible: mr.asking; x: 46; anchors.verticalCenter: parent.verticalCenter; text: "Switch to Game mode?"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                    Row { visible: mr.asking; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } spacing: 6
                        Rectangle { width: 58; height: 26; radius: 13; color: cma.containsMouse ? Theme.cardHover : Theme.faint
                            Text { anchors.centerIn: parent; text: "Cancel"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 11 }
                            MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; onClicked: root.confirmGame = false } }
                        Rectangle { width: 58; height: 26; radius: 13; color: Theme.accent
                            Text { anchors.centerIn: parent; text: "Enable"; color: Theme.accentText; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Medium }
                            MouseArea { anchors.fill: parent; onClicked: { root.confirmGame = false; Sys.setMode("game"); } } }
                    }
                }
            }
        }
    }

    // ---- Wi-Fi / Bluetooth menus (slide over the page)
    Item {
        id: sheetBox
        anchors.fill: parent
        readonly property bool on: Ui.sheet !== ""
        opacity: on ? 1 : 0
        visible: opacity > 0.01
        scale: 0.96 + 0.04 * opacity
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Rectangle { anchors.fill: parent; color: Theme.bg }
        MouseArea { anchors.fill: parent }
        Loader {
            anchors.fill: parent
            active: sheetBox.on || sheetBox.opacity > 0.01
            source: Ui.sheet === "bluetooth" ? "Bluetooth.qml" : Ui.sheet === "wifi" ? "Wifi.qml" : Ui.sheet === "audio" ? "AudioSheet.qml" : ""
        }
    }
}
