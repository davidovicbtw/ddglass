pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// ddai assistant state, driven by the `ddai` script through IPC: `ddglass ai <state> <text>`.
// state: idle | emote | setup | listening | thinking | speaking | answer | error
// While listening / speaking / in the setup the script streams spectrum frames (14 numbers per line)
// through a FIFO; they land in `levels` and make the eyes + visualiser move.
Singleton {
    id: root
    property string state: "idle"
    property string text: ""
    property bool hover: false
    property string emotion: ""          // face expression on the eyes (happy, star, love ...) while it lasts
    property int emoteSeq: 0
    property var levels: []
    property real level: 0
    property double lastFeed: 0
    readonly property bool active: state !== "idle"
    readonly property bool showsText: state === "answer" || state === "error" || state === "speaking" || state === "confirm" || state === "password"
    readonly property bool wantLevels: state === "listening" || state === "speaking" || state === "setup"

    function set(s, t) {
        if (s === "setup" && state === "setup") return;     // Ctrl is held while typing in the setup
        state = s;
        text = t || "";
        if (s === "setup" || s === "speaking") dismiss.stop();
        else if (s === "confirm" || s === "password") { dismiss.interval = 120000; dismiss.restart(); }
        else if (s === "answer" || s === "error") { dismiss.interval = Math.min(45000, Math.max(7000, text.length * 70)); dismiss.restart(); }
        else if (s === "idle") dismiss.stop();
        else { dismiss.interval = 90000; dismiss.restart(); }   // safety net if the script dies mid-way
    }
    function close() { dismiss.stop(); emoteT.stop(); emotion = ""; state = "idle"; text = ""; }

    // a face expression. On a resting notch it unfolds a small face; otherwise the eyes of the current panel change.
    function emote(name, secs) {
        if (!Config.aiEmotes || !name) return;
        const d = (secs > 0 ? secs : Config.aiEmoteSecs) * 1000;
        emotion = name; emoteSeq++;
        if (state === "idle") { state = "emote"; text = ""; dismiss.interval = d + 500; dismiss.restart(); }
        else if (state === "emote") { dismiss.interval = d + 500; dismiss.restart(); }
        emoteT.interval = d; emoteT.restart();
    }
    Timer { id: emoteT; onTriggered: root.emotion = "" }

    function feed(line) {
        const v = line.trim().split(" ").map(Number).filter(x => !isNaN(x));
        if (v.length === 0) return;
        lastFeed = Date.now();
        levels = v;
        level = v.reduce((a, b) => a + b, 0) / v.length;
    }
    onWantLevelsChanged: {
        if (wantLevels) lv.running = true;
        else { lv.running = false; levels = []; level = 0; }
    }

    Timer { id: dismiss; onTriggered: { if (root.hover && root.showsText) restart(); else root.close(); } }
    // no frames for a moment (speech pause, mic closed): let the bars fall back
    Timer { interval: 200; repeat: true; running: root.levels.length > 0; onTriggered: if (Date.now() - root.lastFeed > 260) { root.levels = []; root.level = 0; } }
    Process {
        id: lv
        command: ["cat", Quickshell.env("XDG_RUNTIME_DIR") + "/ddai/levels"]
        stdout: SplitParser { onRead: line => root.feed(line) }
        onExited: if (root.wantLevels) again.start()
    }
    Timer { id: again; interval: 250; onTriggered: if (root.wantLevels) lv.running = true }
}
