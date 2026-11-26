import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth
import "singletons"

PanelWindow {
    id: win
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // idle: only the island takes input. spotlight / wallpapers: the whole screen does, so a click outside closes it.
    mask: Region { item: win.modal ? scrim : pill }
    WlrLayershell.namespace: "ddglass-island"
    WlrLayershell.keyboardFocus: win.modal || (win.mode === "ai" && (Ai.state === "setup" || Ai.state === "confirm" || Ai.state === "password")) || (Ui.open && win.interactive) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var player: Mpris.players.values.find(x => x.isPlaying) || null
    // with notchScreen=all every monitor has a notch, but only the focused monitor's one reacts (the rest stay idle clocks)
    readonly property bool interactive: Config.notchScreen !== "all" || !Hyprland.focusedMonitor || !screen || Hyprland.focusedMonitor.name === screen.name
    readonly property bool modal: interactive && (Ui.spotlight || Ui.walls || Ui.powerMenu)
    readonly property string mode: !interactive ? "idle" : Ui.spotlight ? "spotlight" : Ui.walls ? "walls" : Ui.powerMenu ? "power" : Ai.active ? "ai" : Ui.open ? "page" : Ui.peek && Jarvis.shown ? "jarvis" : Ui.peek ? "peek" : Ui.flashOn ? "flash" : Ui.osdOn ? "osd" : Ui.toast ? "toast" : "idle"
    readonly property bool eyesIdle: Config.aiIdle === "eyes" && Config.aiSetup && !(Rec.active && Config.liveRecording)
    readonly property real peekW: 410
    readonly property real flashW: Ui.flashKind === "ws" ? 140 : Ui.flashKind === "media" ? 400 : 240
    readonly property real flashH: Ui.flashKind === "media" ? 68 : Ui.flashKind === "ws" ? Config.idleHeight : 50
    readonly property bool dropStyle: Config.launcherStyle === "drop"
    // launcher open animation (setting launcherAnim): easing for the notch growing into the search box
    readonly property string lAnim: Config.launcherAnim
    readonly property bool lGrow: mode === "spotlight" && growing
    readonly property int lType: !lGrow ? Easing.OutCubic : lAnim === "smooth" ? Easing.OutQuint : lAnim === "snappy" ? Easing.OutCubic : lAnim === "elastic" ? Easing.OutElastic : lAnim === "zoom" ? Easing.OutExpo : lAnim === "slide" ? Easing.OutCirc : lAnim === "fade" ? Easing.InOutSine : lAnim === "drift" ? Easing.InOutQuart : Easing.OutBack
    readonly property int lMs: !lGrow ? 300 : lAnim === "snappy" ? 200 : lAnim === "elastic" ? 760 : lAnim === "fade" ? 420 : lAnim === "drift" ? 640 : lAnim === "smooth" ? 440 : lAnim === "zoom" ? 360 : lAnim === "slide" ? 380 : 480
    readonly property real wantW: mode === "spotlight" && !dropStyle ? Config.launcherWidth : mode === "walls" ? 820 : mode === "power" ? 388 : mode === "ai" ? aiBox.wantW : mode === "peek" ? peekW : mode === "jarvis" ? 430 : mode === "page" ? (Ui.pageName === "home" ? 440 : Config.openWidth) : mode === "flash" ? flashW : mode === "osd" ? 250 : mode === "toast" ? 440 : (player ? Config.idleWidth + 64 : Config.idleWidth) + (Rec.active && Config.liveRecording ? 64 : 0) + (Jarvis.shown ? 34 : 0)
    readonly property real wantH: mode === "spotlight" && !dropStyle ? Ui.spotlightH : mode === "walls" ? 280 : mode === "power" ? 140 : mode === "ai" ? aiBox.wantH : mode === "page" ? (Ui.pageName === "home" ? 100 : Config.openHeight) : mode === "jarvis" ? jarvisBox.wantH : mode === "flash" ? flashH : mode === "osd" ? 46 : mode === "toast" ? 78 : Config.idleHeight

    readonly property real wantY: Config.topGap
    // Apple-style: opening springs out with a soft overshoot, closing settles without bounce
    property real lastArea: 0
    property bool growing: false
    onWantWChanged: updGrow()
    onWantHChanged: updGrow()
    function updGrow() { const a = wantW * wantH; growing = a > lastArea; lastArea = a; }

    SystemClock { id: clock; precision: Config.seconds ? SystemClock.Seconds : SystemClock.Minutes }

    Timer { id: closeTimer; interval: Config.closeDelay; onTriggered: { Ui.hovered = false; Ui.engaged = false; } }
    Timer { id: toastTimer; interval: Math.round(Config.toastSeconds * 1000); onTriggered: Ui.toast = false }
    Timer { id: osdTimer; interval: 1400; onTriggered: Ui.osdOn = false }
    Timer { id: ready; interval: 4000; running: true }
    Timer { id: flashTimer; onTriggered: Ui.flashOn = false }
    function flash(kind, data, ms) {
        if (!Config.liveActivities || ready.running) return;
        if (kind === "ws" && !Config.liveWorkspace || kind === "media" && !Config.liveMusic || kind === "power" && !Config.liveCharger) return;
        Ui.flash(kind, data);
        flashTimer.interval = ms;
        flashTimer.restart();
    }
    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            const w = Hyprland.focusedWorkspace;
            if (w) win.flash("ws", { id: w.id, name: w.name }, 900);
        }
    }
    Connections {
        target: win.player
        ignoreUnknownSignals: true
        function onTrackTitleChanged() { mediaDebounce.restart(); }
    }
    Timer {
        id: mediaDebounce
        interval: 500
        onTriggered: if (win.player && win.player.trackTitle) win.flash("media", { title: win.player.trackTitle, artist: win.player.trackArtist || "", art: win.player.trackArtUrl || "" }, 3200)
    }
    Connections {
        target: Sys
        function onChargingChanged() { if (Sys.hasBattery && !ready.running) Sounds.play(Sys.charging ? "power-plug" : "power-unplug"); if (Sys.hasBattery) win.flash("power", { charging: Sys.charging, pct: Math.round(Sys.percent) }, 2400); }
    }
    Connections { target: Drives; function onListChanged() {} }   // keeps the removable-media watcher alive
    Connections {
        target: Notifs
        function onArrived() { Ui.toast = true; toastTimer.restart(); Sounds.play("message-new-instant", 400); }
    }
    Connections {
        target: Ui
        function onOsdOnChanged() { if (Ui.osdOn) osdTimer.restart(); }
        function onOsdValueChanged() { osdTimer.restart(); }
        function onPageChanged() { win.syncWatch(); if (Ui.pageName === "notifs") Notifs.unread = 0; }
        function onOpenChanged() { win.syncWatch(); if (!Ui.open) { stage.snapBack(); Ui.powerSel = 0; } }
    }
    Connections {
        target: Audio
        function onVolumeChanged() { if (!ready.running) { Ui.showOsd("vol", Audio.volume, Audio.muted); Sounds.play("audio-volume-change", 180); } }
        function onMutedChanged() { if (!ready.running) Ui.showOsd("vol", Audio.volume, Audio.muted); }
    }
    function syncWatch() { Sys.watch = Ui.open && (Ui.pageName === "system" || Ui.pageName === "home"); }

    // ------------------------------------------------------------------ the island
    // dim + click catcher while a modal is up
    Rectangle {
        id: scrim
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0)
        Behavior on color { ColorAnimation { duration: 320 } }
        MouseArea { anchors.fill: parent; enabled: win.modal; onClicked: Ui.close() }
    }

    Shape {
        id: earL
        visible: pill.visible && pill.y < 1.5
        x: pill.x - 14; y: 0; width: 14; height: 14
        preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: pill.color; strokeColor: "transparent"
            startX: 0; startY: 0
            PathLine { x: 14; y: 0 }
            PathLine { x: 14; y: 14 }
            PathArc { x: 0; y: 0; radiusX: 14; radiusY: 14; direction: PathArc.Counterclockwise } }
    }
    Shape {
        id: earR
        visible: pill.visible && pill.y < 1.5
        x: pill.x + pill.width; y: 0; width: 14; height: 14
        preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: pill.color; strokeColor: "transparent"
            startX: 14; startY: 0
            PathLine { x: 0; y: 0 }
            PathLine { x: 0; y: 14 }
            PathArc { x: 14; y: 0; radiusX: 14; radiusY: 14; direction: PathArc.Clockwise } }
    }

    // ------------------------------------------------------------------ liquid drop launcher
    // The notch sags, a drop stretches out of it on a thinning neck, pinches off and settles below.
    // Closing does the reverse: the drop climbs back up, the neck reforms and it is absorbed.
    Item {
        id: drop
        anchors.fill: parent
        readonly property bool on: win.mode === "spotlight" && win.dropStyle
        readonly property real cx: width / 2
        readonly property real nb: Config.topGap + Config.idleHeight   // notch bottom edge
        readonly property real gap: 14                                 // resting distance below the notch
        readonly property real fullW: Config.launcherWidth
        property real bt: nb
        property real bb: nb
        property real bw: 44
        readonly property real d: bt - nb
        readonly property real s: Math.max(0, Math.min(1, d / (gap - 4)))   // 0 = thick neck, 1 = pinched off
        visible: !Ui.hideIsland && (bb - bt > 0.5 || d < 0.5 && bb - nb > 0.5)

        Binding { target: drop; property: "bt"; value: drop.on ? drop.nb + drop.gap : drop.nb }
        Binding { target: drop; property: "bb"; value: drop.on ? drop.nb + drop.gap + Ui.spotlightH : drop.nb }
        Binding { target: drop; property: "bw"; value: drop.on ? drop.fullW : 44 }

        // the bottom leads, the top follows: that is the stretch
        Behavior on bb { enabled: Config.animations; NumberAnimation { duration: drop.on ? 440 : 320; easing.type: drop.on ? Easing.OutCubic : Easing.InOutCubic } }
        Behavior on bt { enabled: Config.animations; SequentialAnimation {
            PauseAnimation { duration: drop.on ? 90 : 0 }
            NumberAnimation { duration: drop.on ? 420 : 260; easing.type: drop.on ? Easing.InOutCubic : Easing.InCubic } } }
        Behavior on bw { enabled: Config.animations; SequentialAnimation {
            PauseAnimation { duration: drop.on ? 60 : 0 }
            NumberAnimation { duration: drop.on ? 400 : 300; easing.type: Easing.OutCubic } } }

        // neck: an hourglass between the notch and the drop, scaled to nothing as it pinches
        Shape {
            anchors.fill: parent
            visible: drop.s < 0.99 && drop.d > 0.2
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                id: nk
                readonly property real a: 24 * (1 - drop.s)
                readonly property real a2: Math.min(a, drop.bw / 2 - 6)
                readonly property real h: a * 0.32
                readonly property real m: (drop.nb + drop.bt) / 2
                fillColor: Theme.bg; strokeColor: "transparent"
                startX: drop.cx - nk.a; startY: drop.nb - 1
                PathQuad { x: drop.cx - nk.a2; y: drop.bt + 1; controlX: drop.cx - nk.h; controlY: nk.m }
                PathLine { x: drop.cx + nk.a2; y: drop.bt + 1 }
                PathQuad { x: drop.cx + nk.a; y: drop.nb - 1; controlX: drop.cx + nk.h; controlY: nk.m }
                PathLine { x: drop.cx - nk.a; y: drop.nb - 1 }
            }
        }

        Rectangle {
            id: blob
            x: drop.cx - drop.bw / 2; y: drop.bt
            width: drop.bw; height: Math.max(0, drop.bb - drop.bt)
            radius: Math.min(34, width / 2, height / 2)
            color: Theme.bg
            clip: true

            Item {
                id: spot
                x: (parent.width - drop.fullW) / 2; y: 0
                width: drop.fullW; height: Ui.spotlightH
                property real shown: drop.on ? 1 : 0
                Behavior on shown { SequentialAnimation {
                    PauseAnimation { duration: drop.on && Config.animations ? 240 : 0 }
                    NumberAnimation { duration: drop.on ? 220 : 70; easing.type: Easing.OutCubic } } }
                opacity: shown; visible: shown > 0.01
                Loader {
                    anchors { fill: parent; margins: 16 }
                    active: drop.on || spot.shown > 0.01
                    source: "pages/Launcher.qml"
                }
            }
        }
    }

    Rectangle {
        id: pill
        x: (parent.width - width) / 2
        y: win.wantY
        width: win.wantW
        height: win.wantH
        radius: Math.min(height / 2, win.modal ? 34 : 42)
        // always pitch black, like the real notch
        color: Theme.bg
        clip: true
        visible: !Ui.hideIsland

        // MacBook notch: glued to the top edge, only the bottom corners are round
        Rectangle {
            visible: pill.y < 1.5
            x: 0; y: 0; width: parent.width; height: pill.radius
            color: pill.color
        }

        Behavior on width { NumberAnimation { duration: win.mode === "ai" ? 440 / Config.aiSpeed : win.mode === "spotlight" ? win.lMs : win.growing ? 460 : 300; easing.type: win.mode === "ai" ? Easing.OutQuint : win.mode === "spotlight" ? win.lType : win.growing ? Easing.OutBack : Easing.OutCubic; easing.overshoot: win.modal || win.mode === "page" ? 0.9 : 1.4; easing.amplitude: 1.0; easing.period: 0.45 } enabled: Config.animations }
        Behavior on height { NumberAnimation { duration: win.mode === "ai" ? 480 / Config.aiSpeed : win.mode === "spotlight" ? win.lMs + 20 : win.growing ? 480 : 300; easing.type: win.mode === "ai" ? Easing.OutQuint : win.mode === "spotlight" ? win.lType : win.growing ? Easing.OutBack : Easing.OutCubic; easing.overshoot: win.modal || win.mode === "page" ? 0.9 : 1.4; easing.amplitude: 1.0; easing.period: 0.45 } enabled: Config.animations }
        Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } enabled: Config.animations }

        HoverHandler {
            enabled: !win.modal
            onHoveredChanged: {
                if (hovered) { closeTimer.stop(); Ui.hovered = true; }
                else closeTimer.restart();
            }
        }
        WheelHandler {
            blocking: false
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: ev => stage.onScroll(ev)
        }

        // ---- idle: just the clock
        Item {
            id: idle
            anchors.fill: parent
            // the clock only comes back once the live activity / osd / toast on top has fully faded out
            readonly property real k: (win.mode === "idle" || win.mode === "peek" || win.mode === "spotlight" && win.dropStyle) && !flashBox.visible && !osdBox.visible && !toastBox.visible && !(win.eyesIdle && win.mode === "idle") ? 1 : 0
            opacity: k
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 120 } }
            Row {
                anchors.centerIn: parent
                spacing: 8
                // recording live activity: steady red dot + elapsed time (ticks once a second, only while recording)
                Rectangle { visible: Rec.active && Config.liveRecording; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: Theme.danger }
                Text { visible: Rec.active && Config.liveRecording; anchors.verticalCenter: parent.verticalCenter; text: Rec.label; color: Theme.danger
                    font.family: Theme.mono; font.pixelSize: 11 }
                JarvisMark { visible: Jarvis.shown; anchors.verticalCenter: parent.verticalCenter; unit: 0.9 }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatTime(clock.date, Config.clock24 ? (Config.seconds ? "HH:mm:ss" : "HH:mm") : (Config.seconds ? "h:mm:ss AP" : "h:mm AP"))
                    color: Theme.fg
                    font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
            }
        }



        // ---- ddai: eyes at rest, unfolds into a panel while listening (see AiPanel.qml)
        AiPanel { id: aiBox; anchors.fill: parent; inAi: win.mode === "ai"; idleEyes: win.eyesIdle && win.mode === "idle" }

        // ---- jarvis: hovering the notch while Jarvis runs unfolds what it hears / says
        Item {
            id: jarvisBox
            anchors.fill: parent
            transformOrigin: Item.Top
            scale: 0.92 + 0.08 * opacity
            readonly property real k: win.mode === "jarvis" ? 1 : 0
            readonly property string body: Jarvis.said !== "" ? Jarvis.said : Jarvis.heard
            readonly property real wantH: Math.max(64, Math.min(170, 56 + (body === "" ? 0 : Math.ceil(body.length / 52) * 18)))
            opacity: k
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: win.mode === "jarvis" ? 260 : 90 } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.engaged = true }
            Row {
                id: jHead
                anchors { left: parent.left; leftMargin: 20; top: parent.top; topMargin: 10 }
                spacing: 9
                JarvisMark { anchors.verticalCenter: parent.verticalCenter; unit: 1.1 }
                Text { anchors.verticalCenter: parent.verticalCenter; text: "Jarvis · " + Jarvis.label; color: Jarvis.tint
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                    Behavior on color { ColorAnimation { duration: 200 } } }
            }
            Text {
                visible: Jarvis.said !== "" && Jarvis.heard !== ""
                anchors { right: parent.right; rightMargin: 20; top: parent.top; topMargin: 11 }
                width: parent.width - 220; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
                text: "“" + Jarvis.heard + "”"; color: Theme.fg; opacity: 0.45
                font.family: Theme.font; font.pixelSize: 11; font.italic: true
            }
            Text {
                id: jBody
                anchors { left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 20; top: jHead.bottom; topMargin: 7 }
                visible: text !== ""
                text: jarvisBox.body
                color: Theme.fg; wrapMode: Text.Wrap; maximumLineCount: 6; elide: Text.ElideRight
                font.family: Theme.font; font.pixelSize: 13
                opacity: Jarvis.said !== "" ? 0.95 : 0.6
                font.italic: Jarvis.said === ""
            }
        }

        // ---- peek: hover widens the notch sideways (tray left, status right); a click opens the page
        Item {
            id: peekBox
            anchors.fill: parent
            transformOrigin: Item.Top
            scale: 0.9 + 0.1 * opacity
            readonly property real k: win.mode === "peek" ? 1 : 0
            opacity: k
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: win.mode === "peek" ? 220 : 90 } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.engaged = true }

            // left (nothing in the tray): workspace dots
            Row {
                id: pips
                visible: trayRow.count === 0
                anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                spacing: 6
                Repeater {
                    model: 5
                    Rectangle {
                        required property int index
                        readonly property bool cur: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === index + 1
                        readonly property bool used: !!Hyprland.workspaces.values.find(w => w.id === index + 1)
                        width: cur ? 16 : 6; height: 6; radius: 3
                        anchors.verticalCenter: parent.verticalCenter
                        color: cur ? Theme.accent : Theme.fg
                        opacity: cur ? 1 : used ? 0.55 : 0.2
                    }
                }
            }
            // left: system tray
            Row {
                id: trayRow
                property real inK: win.mode === "peek" ? 1 : 0
                Behavior on inK { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.6 } enabled: Config.animations }
                transformOrigin: Item.Left
                scale: 0.7 + 0.3 * inK
                readonly property int count: tray.count
                anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                spacing: 8
                Repeater {
                    id: tray
                    model: SystemTray.items.values.filter(i => !/nm-applet|network ?manager/i.test((i.id || "") + " " + (i.title || ""))).slice(0, 6)
                    delegate: Item {
                        id: ti
                        required property var modelData
                        width: 18; height: 18
                        Image { anchors.centerIn: parent; width: 15; height: 15; source: ti.modelData.icon; sourceSize: Qt.size(32, 32); opacity: tma.containsMouse ? 1 : 0.85
                            scale: tma.containsMouse ? 1.3 : 1
                            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2 } } }
                        MouseArea {
                            id: tma
                            anchors.fill: parent; anchors.margins: -3
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: m => {
                                if (m.button === Qt.RightButton && ti.modelData.hasMenu) ti.modelData.display(win, ti.mapToItem(null, 0, 0).x, pill.height);
                                else ti.modelData.activate();
                            }
                        }
                    }
                }
            }

            // right: bluetooth, wifi, volume, battery
            Row {
                id: statusRow
                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                spacing: 11
                property real inK: win.mode === "peek" ? 1 : 0
                Behavior on inK { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.6 } enabled: Config.animations }
                transformOrigin: Item.Right
                scale: 0.7 + 0.3 * inK
                Text { visible: !!Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled; anchors.verticalCenter: parent.verticalCenter
                    text: "\uf293"; color: Theme.fg; opacity: 0.85; font.family: Theme.icons; font.pixelSize: 12 }
                Text { anchors.verticalCenter: parent.verticalCenter
                    text: Net.wired && !Net.ssid ? "\uf796" : "\uf1eb"; color: Net.connected ? Theme.fg : Theme.dim; opacity: Net.connected ? 0.85 : 0.6
                    font.family: Theme.icons; font.pixelSize: 12 }
                Text { anchors.verticalCenter: parent.verticalCenter
                    text: Audio.muted || Audio.volume <= 0.001 ? "\uf6a9" : "\uf028"; color: Theme.fg; opacity: 0.85; font.family: Theme.icons; font.pixelSize: 12 }
                Row {
                    visible: Sys.hasBattery
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Text { anchors.verticalCenter: parent.verticalCenter
                        text: Math.round(Sys.percent) + "%"; color: Theme.fg; font.family: Theme.mono; font.pixelSize: 11 }
                    Text { anchors.verticalCenter: parent.verticalCenter
                        readonly property real p: Sys.percent
                        text: Sys.charging ? "\uf0e7" : p > 87 ? "\uf240" : p > 62 ? "\uf241" : p > 37 ? "\uf242" : p > 12 ? "\uf243" : "\uf244"
                        color: Sys.charging ? Theme.accent : p <= 15 ? Theme.danger : Theme.fg
                        font.family: Theme.icons; font.pixelSize: 13 }
                }
            }
        }

        // ---- live activity (workspace / track / charger)
        Item {
            id: flashBox
            anchors.fill: parent
            transformOrigin: Item.Top
            scale: 0.9 + 0.1 * opacity
            readonly property real k: win.mode === "flash" ? 1 : 0
            opacity: k
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: flashBox.k > 0 ? 150 : 90 } }

            // workspaces: five dots, the active one stretches into a capsule
            Item {
                visible: Ui.flashKind === "ws"
                anchors.centerIn: parent
                width: wsRow.width; height: 10
                readonly property int wid: Ui.flashKind === "ws" && Ui.flashData.id ? Ui.flashData.id : 0
                Row {
                    id: wsRow
                    visible: parent.wid >= 1 && parent.wid <= 5
                    spacing: 7
                    Repeater {
                        model: 5
                        Rectangle {
                            required property int index
                            readonly property bool cur: index + 1 === parent.parent.wid
                            readonly property bool used: !!Hyprland.workspaces.values.find(w => w.id === index + 1)
                            width: cur ? 22 : 7; height: 7; radius: 3.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: cur ? Theme.accent : Theme.fg
                            opacity: cur ? 1 : used ? 0.55 : 0.2
                            Behavior on width { SpringAnimation { spring: 6; damping: 0.5; epsilon: 0.3 } }
                            Behavior on opacity { NumberAnimation { duration: 140 } }
                        }
                    }
                }
                // special / out-of-range workspaces get a name instead
                Text {
                    visible: !wsRow.visible
                    anchors.centerIn: parent
                    text: Ui.flashData.name || ""
                    color: Theme.fg; font.family: Theme.font; font.weight: Font.Medium; font.pixelSize: 13
                }
            }
            // track change
            Row {
                visible: Ui.flashKind === "media"
                anchors { fill: parent; leftMargin: 14; rightMargin: 18 }
                spacing: 14
                Rectangle {
                    width: 44; height: 44; radius: 12; color: Theme.card; clip: true
                    anchors.verticalCenter: parent.verticalCenter
                    Image { anchors.fill: parent; source: Ui.flashKind === "media" ? (Ui.flashData.art || "") : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(88, 88) }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 60; spacing: 2
                    Text { width: parent.width; elide: Text.ElideRight; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Medium; text: Ui.flashData.title || "" }
                    Text { width: parent.width; elide: Text.ElideRight; color: Theme.dim; font.family: Theme.font; font.weight: Font.Medium; font.pixelSize: 13; text: Ui.flashData.artist || "" }
                }
            }
            // charger
            Row {
                visible: Ui.flashKind === "power"
                anchors.centerIn: parent
                spacing: 12
                Text { anchors.verticalCenter: parent.verticalCenter; text: Ui.flashData.charging ? "\uf0e7" : "\uf240"; color: Ui.flashData.charging ? Theme.accent : Theme.fg; font.family: Theme.icons; font.pixelSize: 16 }
                Text { anchors.verticalCenter: parent.verticalCenter; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium
                    text: Ui.flashData.charging ? "Charging" : "On battery" }
                Text { anchors.verticalCenter: parent.verticalCenter; color: Theme.dim; font.family: Theme.mono; font.pixelSize: 12; text: (Ui.flashData.pct || 0) + "%" }
            }
            MouseArea { anchors.fill: parent; onClicked: { Ui.flashOn = false; Ui.pinned = true; Ui.setPage(Ui.pageNames.indexOf("home")); } }
        }

        // ---- osd
        Item {
            id: osdBox
            anchors.fill: parent
            transformOrigin: Item.Top
            scale: 0.9 + 0.1 * opacity
            readonly property real k: win.mode === "osd" ? 1 : 0
            opacity: k
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 140 } }
            Text {
                id: osdIcon
                anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                color: Theme.fg; font.family: Theme.icons; font.pixelSize: 15; width: 20
                text: Ui.osdKind === "bright" ? "" : (Ui.osdMuted || Ui.osdValue <= 0.001 ? "" : Ui.osdValue < 0.5 ? "" : "")
            }
            Rectangle {
                anchors { left: osdIcon.right; leftMargin: 12; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                height: 4; radius: 2; color: Theme.faint
                Rectangle {
                    height: parent.height; radius: 2; color: Ui.osdMuted ? Theme.dim : Theme.fg
                    width: parent.width * Math.max(0, Math.min(1, Ui.osdValue))
                    Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }
            }
        }

        // ---- toast: newest notification
        Item {
            id: toastBox
            anchors.fill: parent
            transformOrigin: Item.Top
            scale: 0.9 + 0.1 * opacity
            readonly property real k: win.mode === "toast" ? 1 : 0
            opacity: k
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Row {
                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                spacing: 14
                Image {
                    width: 40; height: 40; anchors.verticalCenter: parent.verticalCenter
                    source: Notifs.latest ? Notifs.latest.icon : ""
                    visible: status === Image.Ready
                    sourceSize: Qt.size(80, 80); fillMode: Image.PreserveAspectFit
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 54; spacing: 3
                    Text { width: parent.width; elide: Text.ElideRight; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium
                        text: Notifs.latest ? Notifs.latest.summary : "" }
                    Text { width: parent.width; elide: Text.ElideRight; color: Theme.dim; font.family: Theme.font; font.pixelSize: 12
                        text: Notifs.latest ? (Notifs.latest.app ? Notifs.latest.app + "  ·  " : "") + Notifs.latest.body.replace(/<[^>]*>/g, "").split("\n")[0] : "" }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: { Ui.toast = false; Ui.openPage("notifs"); } }
        }

        // ---- spotlight inside the notch (styles: fog, classic)
        Item {
            id: spotIn
            anchors.fill: parent
            property real shown: win.mode === "spotlight" && !win.dropStyle ? 1 : 0
            Behavior on shown { SequentialAnimation {
                PauseAnimation { duration: spotIn.shown < 1 && win.mode === "spotlight" && Config.animations ? 140 : 0 }
                NumberAnimation { duration: win.mode === "spotlight" ? 300 : 90; easing.type: Easing.OutCubic } } }
            opacity: shown; visible: shown > 0.01
            transformOrigin: Item.Top
            scale: win.lAnim === "zoom" ? 0.75 + 0.25 * shown : win.lAnim === "fade" || win.lAnim === "slide" ? 1 : 0.92 + 0.08 * shown
            y: win.lAnim === "slide" ? -36 * (1 - shown) : win.lAnim === "drift" ? 22 * (1 - shown) : 0
            Loader {
                anchors { fill: parent; margins: 16 }
                active: (win.mode === "spotlight" && !win.dropStyle) || spotIn.shown > 0.01
                source: "pages/Launcher.qml"
            }
        }
        // ---- wallpaper picker: the island, grown
        Item {
            id: wallBox
            anchors.fill: parent
            // keep the picker loaded after first use / shortly after login so it opens with thumbnails ready
            property bool keep: false
            Timer { interval: 5000; running: true; onTriggered: wallBox.keep = true }
            property real shown: win.mode === "walls" ? 1 : 0
            Behavior on shown { NumberAnimation { duration: 0 } }
            opacity: shown; visible: shown > 0.01
            Loader {
                anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 30 }
                width: 780; height: 230
                active: wallBox.keep || win.mode === "walls" || wallBox.shown > 0.01
                source: "pages/Wallpaper.qml"
            }
        }

        Item {
            id: powBox
            anchors.fill: parent
            property real shown: win.mode === "power" ? 1 : 0
            Behavior on shown { SequentialAnimation {
                PauseAnimation { duration: win.mode === "power" && Config.animations ? 140 : 0 }
                NumberAnimation { duration: win.mode === "power" ? 300 : 90; easing.type: Easing.OutCubic } } }
            opacity: shown; visible: shown > 0.01
            transformOrigin: Item.Top; scale: 0.92 + 0.08 * shown
            Loader {
                anchors { fill: parent; margins: 14 }
                active: win.mode === "power" || powBox.shown > 0.01
                source: "pages/PowerMenu.qml"
            }
        }

        // ---- the full island
        Item {
            id: panel
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            width: win.wantW; height: win.wantH
            property real shown: win.mode === "page" ? 1 : 0
            Behavior on shown {
                SequentialAnimation {
                    PauseAnimation { duration: win.mode === "page" ? 90 : 0 }
                    NumberAnimation { duration: win.mode === "page" ? 200 : 70; easing.type: Easing.OutCubic }
                }
            }
            opacity: shown
            visible: shown > 0.01
            transformOrigin: Item.Top
            scale: 0.94 + 0.06 * shown
            focus: true
            Connections {
                target: Ui
                function onOpenChanged() { if (Ui.open) panel.forceActiveFocus(); }
                function onPageChanged() { if (Ui.open) panel.forceActiveFocus(); }
            }
            Keys.onEscapePressed: Ui.close()
            Keys.onReleased: ev => {
                if (!ev.isAutoRepeat && [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(ev.key)) Ui.powerHold = false;
            }
            Keys.onPressed: ev => {
                if (Ui.pageName === "power" && [Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down, Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(ev.key)) {
                    if (ev.key === Qt.Key_Left || ev.key === Qt.Key_Up) Ui.powerSel = Math.max(0, Ui.powerSel - 1);
                    else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_Down) Ui.powerSel = Math.min(4, Ui.powerSel + 1);
                    else if (!ev.isAutoRepeat) Ui.powerHold = true;
                    ev.accepted = true;
                }
                else if (ev.key >= Qt.Key_1 && ev.key <= Qt.Key_3) { Ui.setPage(ev.key - Qt.Key_1); ev.accepted = true; }
                else if (ev.key === Qt.Key_Tab) { Ui.setPage((Ui.page + 1) % Ui.pageNames.length); ev.accepted = true; }
                else if (ev.key === Qt.Key_Backtab) { Ui.setPage((Ui.page + Ui.pageNames.length - 1) % Ui.pageNames.length); ev.accepted = true; }
            }

            // header: serif title + page glyphs
            Item {
                id: header
                visible: Ui.pageName !== "home"
                x: 20; y: 8; width: parent.width - 40; height: 24

                Item {
                    id: titleBox
                    visible: false
                    width: 220; height: parent.height; clip: true
                    Repeater {
                        model: Ui.pageTitles
                        Text {
                            required property int index
                            required property string modelData
                            readonly property real d: index - stage.pos
                            anchors.verticalCenter: parent.verticalCenter
                            x: d * 26
                            opacity: Math.max(0, 1 - Math.abs(d) * 1.6)
                            text: modelData
                            color: Theme.fg
                            font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
                        }
                    }
                }
                Row {
                    id: tabs
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    Repeater {
                        model: ["\uf001", "\uf1de", "\uf0f3"]
                        Item {
                            required property int index
                            required property string modelData
                            readonly property bool on: Math.round(stage.pos) === index
                            width: 26; height: 26
                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                color: on ? Theme.fg : Theme.dim
                                font.family: Theme.icons; font.pixelSize: 12
                                Behavior on color { ColorAnimation { duration: 160 } }
                            }
                            MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: Ui.setPage(index)
                                cursorShape: Qt.PointingHandCursor }
                        }
                    }
                }
                Rectangle {
                    // marker follows the animated position
                    y: header.height - 2; height: 2; radius: 1; width: 14; color: Theme.accent
                    x: tabs.x + stage.pos * 30 + 6
                    visible: stage.pos > -0.5
                }
            }

            // page carousel
            Item {
                id: stage
                x: 20; y: Ui.pageName === "home" ? 18 : header.y + header.height + 4
                width: parent.width - 40
                height: parent.height - y - (Ui.pageName === "home" ? 18 : 18)
                clip: true

                property real pos: 0
                property real drag: 0
                property bool dragging: false
                readonly property var cur: pages.itemAt(Ui.page) ? pages.itemAt(Ui.page).item : null
                readonly property bool curOwnsWheel: !!cur && !!cur.ownsWheel

                Behavior on pos {
                    enabled: !stage.dragging
                    NumberAnimation { duration: Theme.dur; easing.type: Easing.OutQuint }
                }
                Component.onCompleted: pos = Ui.page
                Connections { target: Ui; function onPageChanged() { if (!stage.dragging) stage.pos = Ui.page; } }

                function snapBack() { drag = 0; dragging = false; wheelEnd.stop(); pos = Ui.page; }

                // mouse wheel: one notch = one page. touchpad: the pages follow your fingers, then snap.
                function onScroll(ev) {
                    if (win.mode !== "page" || cool.running) return;
                    const px = ev.pixelDelta, ad = ev.angleDelta;
                    const hasPx = px.x !== 0 || px.y !== 0;
                    // a real wheel sends whole 120-unit notches with no pixel delta; everything else is a touchpad
                    const notch = !hasPx && (Math.abs(ad.x) >= 120 || Math.abs(ad.y) >= 120) && ad.x % 120 === 0 && ad.y % 120 === 0;
                    const touch = !notch;
                    const sx = hasPx ? px.x : ad.x * 0.5, sy = hasPx ? px.y : ad.y * 0.5;
                    const horiz = Math.abs(sx) > Math.abs(sy);
                    if (!horiz && curOwnsWheel) return;
                    let d = horiz ? sx : sy;
                    if (Config.invertScroll) d = -d;
                    if (d === 0) return;
                    if (!touch) {
                        Ui.setPage(Ui.page + (d < 0 ? 1 : -1));
                        cool.restart();
                        return;
                    }
                    dragging = true;
                    drag = Math.max(-Config.swipeDistance, Math.min(Config.swipeDistance, drag - d));
                    const raw = Ui.page + drag / Config.swipeDistance;
                    pos = Math.max(0, Math.min(Ui.pageNames.length - 1, raw));
                    wheelEnd.restart();
                }
                Timer {
                    id: wheelEnd
                    interval: 90
                    onTriggered: {
                        const o = stage.drag / Config.swipeDistance;
                        stage.dragging = false;
                        stage.drag = 0;
                        if (Math.abs(o) > 0.2) { Ui.setPage(Ui.page + (o > 0 ? 1 : -1)); cool.restart(); }
                        stage.pos = Ui.page;
                    }
                }
                Timer { id: cool; interval: 260 }

                Repeater {
                    id: pages
                    model: 3
                    Loader {
                        required property int index
                        readonly property real d: index - stage.pos
                        width: stage.width; height: stage.height
                        active: Math.abs(d) < 1.2
                        visible: Math.abs(d) < 1
                        x: d * stage.width * 0.28
                        opacity: Math.max(0, 1 - Math.abs(d) * 1.5)
                        scale: 1 - Math.abs(d) * 0.05
                        source: "pages/" + ["Home", "Controls", "Notifs"][index] + ".qml"
                    }
                }
            }
        }
    }
}
