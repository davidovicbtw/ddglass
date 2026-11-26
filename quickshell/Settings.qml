import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "singletons"
import "settings"
import "settings/Util.js" as U

// ddglass settings (SUPER+O). Loaded lazily by shell.qml, destroyed on close.
// Shell keys are written on Apply (`ddglass set`); glass / window keys also apply live (debounced, nothing written)
// and Cancel re-applies the saved state. Schema, ranges, defaults and validation come from the CLIs, not from here.
PanelWindow {
    id: win
    signal done()
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "ddglass-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"
    readonly property var cats: ["Glass", "Windows", "Notch", "ddai", "Lock screen", "Launcher", "Power & idle", "System"]
    readonly property var catGlyphs: ["", "", "", "", "", "", "", ""]
    property int catIdx: 0
    property var items: []
    property var byKey: ({})
    property var cur: ({})          // values on disk when the app opened (Cancel returns here)
    property var vals: ({})         // pending values
    property var apps: ({})         // per-app glass: class -> on (pending)
    property var curApps: ({})
    property var profiles: []
    property string selProfile: ""
    property bool hypridle: true
    property bool hyprsunset: true
    property bool loaded: false
    property bool finished: false
    property bool liveDirty: false
    property string status: ""
    readonly property var catItems: items.filter(it => it.cat === cats[catIdx])
    readonly property bool hasChanges: changed("shell").length > 0 || changed("glass").length > 0 || appChanges().length > 0

    // ---------------------------------------------------------------- state helpers
    function setVal(k, v) {
        const nv = Object.assign({}, vals); nv[k] = v; vals = nv;
        if (byKey[k] && byKey[k].scope !== "shell") { liveDirty = true; liveTimer.restart(); }
    }
    function changed(kind) {   // kind: "shell" | "glass" (glass + hypr scopes)
        return items.filter(it => (kind === "shell") === (it.scope === "shell") && String(vals[it.key]) !== String(cur[it.key])).map(it => it.key);
    }
    function appChanges() { return Object.keys(apps).filter(c => curApps[c] === undefined || curApps[c] !== apps[c]); }
    function args(keys) { return keys.map(k => k + "=" + String(vals[k])); }
    function parse(text) {
        const parts = text.split("\n@@\n");
        const a = JSON.parse(parts[0]), b = JSON.parse(parts[1]);
        const all = a.items.concat(b.items), bk = {}, c = {};
        for (const it of all) { bk[it.key] = it; c[it.key] = it.value; }
        byKey = bk; cur = c; vals = Object.assign({}, c);
        apps = Object.assign({}, b.apps); curApps = Object.assign({}, b.apps);
        profiles = b.profiles; hypridle = a.hypridle; hyprsunset = a.hyprsunset;
        items = all; loaded = true;
    }
    function resetAll() {
        const nv = Object.assign({}, vals);
        for (const it of items) nv[it.key] = it.default;
        vals = nv; liveDirty = true; liveTimer.restart();
    }
    function loadProfile(name) {
        selProfile = name; profName.text = name;
        profShow.command = [bin + "ddglass-glass", "profile", "show", name];
        profShow.running = true;
    }
    function glassArgsForProfile() {
        return items.filter(it => it.scope !== "shell" && it.cat === "Glass" && it.key !== "theme").map(it => it.key).filter(k => String(vals[k]) !== String(byKey[k].default)).map(k => k + "=" + String(vals[k]));
    }

    // ---------------------------------------------------------------- close paths
    function cancel() {
        if (finished) return;
        finished = true;
        if (liveDirty) Quickshell.execDetached([bin + "ddglass-glass", "apply"]);   // put the saved glass / window look back
        done();
    }
    function apply() {
        if (finished) return;
        const sh = changed("shell"), gl = changed("glass"), ap = appChanges();
        finished = true;
        if (sh.length) Quickshell.execDetached([bin + "ddglass", "set"].concat(args(sh)));
        if (gl.length || ap.length) Quickshell.execDetached([bin + "ddglass-glass", "set"].concat(args(gl), ap.map(c => "app." + c + "=" + apps[c])));
        else if (liveDirty) Quickshell.execDetached([bin + "ddglass-glass", "apply"]);
        done();
    }
    Component.onDestruction: if (!finished && liveDirty) Quickshell.execDetached([bin + "ddglass-glass", "apply"])

    // ---------------------------------------------------------------- processes
    Process {
        id: loadProc
        running: true
        command: ["sh", "-c", "$HOME/.local/bin/ddglass schema-json; printf '\\n@@\\n'; $HOME/.local/bin/ddglass-glass schema-json"]
        stdout: StdioCollector { onStreamFinished: { try { win.parse(text); } catch (e) { win.status = "Could not read the settings schema"; } } }
    }
    // live glass / window apply: ~80 ms debounce, never touches the disk
    Timer { id: liveTimer; interval: 80; onTriggered: { if (liveProc.running) { restart(); return; } liveProc.command = [win.bin + "ddglass-glass", "live"].concat(win.args(win.changed("glass"))); liveProc.running = true; } }
    Process { id: liveProc }
    Process {
        id: profShow
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const p = JSON.parse(text), nv = Object.assign({}, win.vals);
                    for (const it of win.items) if (it.scope !== "shell" && it.cat === "Glass" && it.key !== "theme") nv[it.key] = it.default;
                    for (const k in p.values) if (win.byKey[k]) nv[k] = p.values[k];
                    nv.base = p.base; nv.perf = p.perf;
                    win.vals = nv; win.liveDirty = true; liveTimer.restart();
                } catch (e) { win.status = "Could not load profile"; }
            }
        }
    }
    Process {
        id: profList
        command: [win.bin + "ddglass-glass", "profile", "list"]
        stdout: StdioCollector { onStreamFinished: win.profiles = text.trim().split("\n").filter(l => l).map(l => ({ name: l.replace("  (built in)", ""), builtin: l.indexOf("(built in)") >= 0 })) }
    }
    Process { id: profOp; stderr: StdioCollector { id: profErr } onExited: code => { win.status = code === 0 ? "" : profErr.text.trim(); profList.running = true; } }
    Process { id: histProc }
    Process { id: emoProc }
    Process { id: aiProc; onExited: { loadProc.running = true; } }

    // ---------------------------------------------------------------- UI
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5)
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; onClicked: win.cancel() }
    }

    Rectangle {
        id: panel
        width: Math.min(1080, parent.width - 40); height: Math.min(660, parent.height - 40)
        x: (parent.width - width) / 2; y: (parent.height - height) / 2
        radius: 28; color: "#000000"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.10); clip: true
        opacity: 0; property real lift: 14
        transform: Translate { y: panel.lift }
        Component.onCompleted: { opacity = 1; lift = 0; }
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on lift { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }
        MouseArea { anchors.fill: parent }

        Item {
            id: keys
            anchors.fill: parent
            focus: true
            Component.onCompleted: forceActiveFocus()
            readonly property bool typing: !!win.activeFocusItem && win.activeFocusItem.hasOwnProperty("cursorPosition")
            Keys.onEscapePressed: { if (typing) keys.forceActiveFocus(); else win.cancel(); }
            Keys.onPressed: ev => {
                if ((ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) && (ev.modifiers & Qt.ControlModifier)) { win.apply(); ev.accepted = true; }
                else if (typing) return;
                else if (ev.key === Qt.Key_Down) { win.catIdx = Math.min(win.cats.length - 1, win.catIdx + 1); ev.accepted = true; }
                else if (ev.key === Qt.Key_Up) { win.catIdx = Math.max(0, win.catIdx - 1); ev.accepted = true; }
                else if (ev.key === Qt.Key_PageDown) { flick.contentY = Math.min(Math.max(0, flick.contentHeight - flick.height), flick.contentY + flick.height * 0.8); ev.accepted = true; }
                else if (ev.key === Qt.Key_PageUp) { flick.contentY = Math.max(0, flick.contentY - flick.height * 0.8); ev.accepted = true; }
            }
        }

        // ---- left: categories
        Column {
            x: 16; y: 20; width: 156; spacing: 2
            Text { text: "Settings"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 17; font.weight: Font.DemiBold; bottomPadding: 12; leftPadding: 8 }
            Repeater {
                model: win.cats
                Rectangle {
                    required property int index
                    required property string modelData
                    width: 156; height: 36; radius: 12
                    color: win.catIdx === index ? Theme.card : cma.containsMouse ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Rectangle { visible: win.catIdx === index; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 3; height: 16; radius: 1.5; color: Theme.accent }
                    Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: win.catGlyphs[index]; color: win.catIdx === index ? Theme.accent : Theme.dim; font.family: Theme.icons; font.pixelSize: 12 }
                    Text { x: 42; anchors.verticalCenter: parent.verticalCenter; text: modelData; color: win.catIdx === index ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: 13; font.weight: win.catIdx === index ? Font.Medium : Font.Normal }
                    MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.catIdx = index }
                }
            }
        }
        Rectangle { x: 188; y: 16; width: 1; height: parent.height - 92; color: Qt.rgba(1, 1, 1, 0.07) }

        // ---- middle: controls
        Flickable {
            id: flick
            x: 204; y: 16; width: parent.width - 204 - 330; height: parent.height - 92
            clip: true; contentHeight: mid.height + 20; boundsBehavior: Flickable.StopAtBounds
            onContentHeightChanged: if (contentY > contentHeight - height) contentY = Math.max(0, contentHeight - height)
            Connections { target: win; function onCatIdxChanged() { flick.contentY = 0; } }
            Column {
                id: mid
                width: flick.width - 14
                spacing: 0
                Text { visible: !win.loaded; text: win.status || "Loading…"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 13; topPadding: 20 }

                // glass profiles
                Item {
                    visible: win.catIdx === 0 && win.loaded
                    width: parent.width; height: visible ? profCol.height + 14 : 0
                    Column {
                        id: profCol
                        width: parent.width; spacing: 8
                        Text { text: "PROFILES"; color: Theme.dim; font.family: Theme.mono; font.pixelSize: 9; font.letterSpacing: 1.5 }
                        Flow {
                            width: parent.width; spacing: 6
                            Repeater {
                                model: win.profiles
                                Rectangle {
                                    required property var modelData
                                    width: pn.width + 22; height: 26; radius: 13
                                    color: win.selProfile === modelData.name ? Theme.accent : pma.containsMouse ? Theme.cardHover : Theme.card
                                    Text { id: pn; anchors.centerIn: parent; text: modelData.name; color: win.selProfile === modelData.name ? Theme.accentText : Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                                    MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.loadProfile(modelData.name) }
                                }
                            }
                        }
                        Row {
                            spacing: 6
                            Rectangle { width: 150; height: 28; radius: 14; color: Theme.card
                                TextInput { id: profName; anchors { fill: parent; leftMargin: 12; rightMargin: 12 } verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 32
                                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; selectByMouse: true
                                    Text { visible: profName.text === ""; text: "profile name"; color: Theme.dim; font: profName.font; anchors.verticalCenter: parent.verticalCenter } } }
                            Repeater {
                                model: [{ t: "Save", op: "save" }, { t: "Rename", op: "rename" }, { t: "Delete", op: "delete" }]
                                Rectangle {
                                    required property var modelData
                                    width: bt.width + 20; height: 28; radius: 14; color: bma.containsMouse ? Theme.cardHover : Theme.card
                                    Text { id: bt; anchors.centerIn: parent; text: modelData.t; color: modelData.op === "delete" ? Theme.danger : Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                                    MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            const n = profName.text.trim();
                                            if (modelData.op === "save") profOp.command = [win.bin + "ddglass-glass", "profile", "save", n].concat(win.glassArgsForProfile());
                                            else if (modelData.op === "rename") profOp.command = [win.bin + "ddglass-glass", "profile", "rename", win.selProfile, n];
                                            else profOp.command = [win.bin + "ddglass-glass", "profile", "delete", win.selProfile || n];
                                            profOp.running = true;
                                        } }
                                }
                            }
                        }
                        Text { visible: win.status !== ""; text: win.status; color: Theme.danger; font.family: Theme.font; font.pixelSize: 11 }
                    }
                }

                // setting rows, with a header whenever the group changes
                Repeater {
                    model: win.loaded ? win.catItems : []
                    Column {
                        id: rowCol
                        required property int index
                        required property var modelData
                        width: mid.width
                        Text { visible: rowCol.index === 0 || win.catItems[rowCol.index - 1].group !== rowCol.modelData.group
                            height: visible ? 34 : 0; verticalAlignment: Text.AlignBottom; bottomPadding: 6
                            text: (rowCol.modelData.group || "").toUpperCase(); color: Theme.dim; font.family: Theme.mono; font.pixelSize: 9; font.letterSpacing: 1.5 }
                        SRow {
                            width: parent.width
                            it: rowCol.modelData
                            val: win.vals[rowCol.modelData.key]
                            onEdited: v => win.setVal(rowCol.modelData.key, v)
                            onResetRequested: win.setVal(rowCol.modelData.key, rowCol.modelData.default)
                        }
                    }
                }

                // per-app glass
                Item {
                    visible: win.catIdx === 0 && win.loaded
                    width: parent.width; height: visible ? appCol.height + 24 : 0
                    Column {
                        id: appCol
                        y: 18; width: parent.width; spacing: 4
                        Text { text: "PER-APP GLASS"; color: Theme.dim; font.family: Theme.mono; font.pixelSize: 9; font.letterSpacing: 1.5; bottomPadding: 4 }
                        Text { width: parent.width; wrapMode: Text.WordWrap; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; bottomPadding: 4
                            text: "Window classes (see `hyprctl clients`). On = glass, off = plain. Takes effect for windows opened afterwards." }
                        Repeater {
                            model: Object.keys(win.apps).sort()
                            Item {
                                required property string modelData
                                width: appCol.width; height: 32
                                Text { x: 2; anchors.verticalCenter: parent.verticalCenter; text: modelData; color: Theme.fg; font.family: Theme.mono; font.pixelSize: 12 }
                                Rectangle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 40; height: 22; radius: 11; color: win.apps[modelData] ? Theme.accent : Theme.faint
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                    Rectangle { y: 3; x: win.apps[modelData] ? 21 : 3; width: 16; height: 16; radius: 8; color: win.apps[modelData] ? Theme.accentText : Theme.fg
                                        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { const a = Object.assign({}, win.apps); a[modelData] = !a[modelData]; win.apps = a; } } }
                            }
                        }
                        Row { spacing: 6; topPadding: 6
                            Rectangle { width: 180; height: 28; radius: 14; color: Theme.card
                                TextInput { id: newApp; anchors { fill: parent; leftMargin: 12; rightMargin: 12 } verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 64
                                    color: Theme.fg; font.family: Theme.mono; font.pixelSize: 12; selectByMouse: true
                                    onAccepted: addApp.go()
                                    Text { visible: newApp.text === ""; text: "window class"; color: Theme.dim; font: newApp.font; anchors.verticalCenter: parent.verticalCenter } } }
                            Rectangle { id: addApp; width: 54; height: 28; radius: 14; color: aam.containsMouse ? Theme.cardHover : Theme.card
                                function go() { const c = newApp.text.trim(); if (/^[A-Za-z0-9_.\-]{1,64}$/.test(c)) { const a = Object.assign({}, win.apps); a[c] = true; win.apps = a; newApp.text = ""; } }
                                Text { anchors.centerIn: parent; text: "Add"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                                MouseArea { id: aam; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: addApp.go() } }
                        }
                    }
                }

                // notes / actions that belong to a category
                // ddai: run the first-run setup again / forget the whole personality
                Row {
                    visible: win.catIdx === 3 && win.loaded
                    spacing: 10; topPadding: 14
                    Rectangle {
                        width: aiSet.width + 28; height: 30; radius: 15; color: aiSetMa.containsMouse ? Theme.cardHover : Theme.card
                        Text { id: aiSet; anchors.centerIn: parent; text: "Run setup again"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                        MouseArea { id: aiSetMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { aiProc.command = [win.bin + "ddai", "setup"]; aiProc.running = true; win.status = "Setup opened in the notch"; win.done(); } }
                    }
                    Rectangle {
                        width: aiRes.width + 28; height: 30; radius: 15; color: aiResMa.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.25) : Theme.card
                        Text { id: aiRes; anchors.centerIn: parent; text: "Reset personality"; color: Theme.danger; font.family: Theme.font; font.pixelSize: 12 }
                        MouseArea { id: aiResMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { aiProc.command = [win.bin + "ddai", "reset"]; aiProc.running = true; win.status = "Personality reset. Hold the right Ctrl to set it up again"; } }
                    }
                }
                // ddai: try every face expression, clear the cards the assistant drew
                Column {
                    visible: win.catIdx === 3 && win.loaded
                    width: parent.width; spacing: 8; topPadding: 14
                    Text { text: "Try an expression"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }
                    Flow {
                        width: parent.width; spacing: 8
                        Repeater {
                            model: [["happy", "😊"], ["star", "🤩"], ["love", "😍"], ["laugh", "😂"], ["wink", "😉"], ["surprised", "😮"], ["cool", "😎"], ["sad", "😢"], ["cry", "😭"], ["angry", "😠"], ["sleepy", "😴"], ["dizzy", "😵"]]
                            Rectangle {
                                width: emoT.implicitWidth + 26; height: 30; radius: 15; color: emoMa.containsMouse ? Theme.cardHover : Theme.card
                                Text { id: emoT; anchors.centerIn: parent; text: modelData[1] + "  " + modelData[0]; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                                MouseArea { id: emoMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { emoProc.command = [win.bin + "ddai", "emote", modelData[0]]; emoProc.running = true; } }
                            }
                        }
                    }
                    Rectangle {
                        width: clrCards.width + 28; height: 30; radius: 15; color: clrCardsMa.containsMouse ? Theme.cardHover : Theme.card
                        Text { id: clrCards; anchors.centerIn: parent; text: "Clear cards on the screen"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                        MouseArea { id: clrCardsMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { emoProc.command = [win.bin + "ddai", "cards-clear"]; emoProc.running = true; } }
                    }
                }
                Text { visible: win.catIdx === 3 && win.status.indexOf("etup") >= 0 || win.catIdx === 3 && win.status.indexOf("Personality") === 0; width: parent.width; wrapMode: Text.WordWrap; text: win.status; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11; topPadding: 6 }
                Text { visible: win.catIdx === 6 && win.loaded && (!win.hypridle || !win.hyprsunset); width: parent.width; wrapMode: Text.WordWrap; topPadding: 14
                    color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
                    text: "Not installed: " + [win.hypridle ? "" : "hypridle (idle dim / lock / display off / suspend)", win.hyprsunset ? "" : "hyprsunset (night light)"].filter(s => s).join(", ") + ".   sudo pacman -S hypridle hyprsunset" }
                Rectangle {
                    visible: win.catIdx === 5 && win.loaded
                    width: clr.width + 28; height: 30; radius: 15; color: clrMa.containsMouse ? Theme.cardHover : Theme.card
                    Text { id: clr; anchors.centerIn: parent; text: "Clear launcher history"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                    MouseArea { id: clrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { histProc.command = ["sh", "-c", "echo '{}' > \"$HOME/.config/ddglass/launcher-history.json\""]; histProc.running = true; win.status = "Launcher history cleared"; } }
                }
                Text { visible: win.catIdx === 5 && win.status === "Launcher history cleared"; text: win.status; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11; topPadding: 6 }
            }
        }

        // ---- right: preview
        Rectangle { x: parent.width - 330; y: 16; width: 1; height: parent.height - 92; color: Qt.rgba(1, 1, 1, 0.07) }
        Preview { x: parent.width - 314; y: 18; width: 290; height: parent.height - 100; vals: win.vals }

        // ---- footer
        Rectangle { x: 16; y: parent.height - 66; width: parent.width - 32; height: 1; color: Qt.rgba(1, 1, 1, 0.07) }
        Text { x: 24; y: parent.height - 44; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
            text: win.hasChanges ? "Unsaved changes" : "↑↓ category   Ctrl+Enter apply   Esc cancel" }
        Row {
            anchors { right: parent.right; rightMargin: 20; bottom: parent.bottom; bottomMargin: 14 }
            spacing: 8
            Rectangle { width: 138; height: 36; radius: 18; color: rsm.containsMouse ? Theme.cardHover : Theme.card
                Text { anchors.centerIn: parent; text: "Reset to defaults"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                MouseArea { id: rsm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.resetAll() } }
            Rectangle { width: 86; height: 36; radius: 18; color: cnm.containsMouse ? Theme.cardHover : Theme.card
                Text { anchors.centerIn: parent; text: "Cancel"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                MouseArea { id: cnm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.cancel() } }
            Rectangle { width: 86; height: 36; radius: 18; color: Theme.accent; opacity: win.loaded ? 1 : 0.4
                Text { anchors.centerIn: parent; text: "Apply"; color: Theme.accentText; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold }
                MouseArea { anchors.fill: parent; enabled: win.loaded; cursorShape: Qt.PointingHandCursor; onClicked: win.apply() } }
        }
    }
}
