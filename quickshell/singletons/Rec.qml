pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// Screen recording state. The `ddglass-rec` script owns the recorder and writes
// $XDG_RUNTIME_DIR/ddglass-rec ("<start epoch>\n<file>"); it pings `recSync` over IPC on start/stop.
Singleton {
    id: root
    property bool active: false
    property double startedAt: 0      // epoch seconds
    property int elapsed: 0           // seconds, ticks only while recording
    property string file: ""
    readonly property string label: {
        const m = Math.floor(elapsed / 60), s = elapsed % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }
    function sync() { check.running = true; }
    function toggle(extra) { Quickshell.execDetached(["sh", "-c", "$HOME/.local/bin/ddglass-rec toggle " + (extra || "")]); }
    Timer {
        interval: 1000; repeat: true; running: root.active; triggeredOnStart: true
        onTriggered: root.elapsed = Math.max(0, Math.floor(Date.now() / 1000 - root.startedAt))
    }
    Process {
        id: check
        running: true
        command: ["sh", "-c", "pgrep -x gpu-screen-reco >/dev/null && cat \"${XDG_RUNTIME_DIR:-/tmp}/ddglass-rec\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const L = text.trim().split("\n");
                const t = parseInt(L[0]);
                if (t > 0) { root.startedAt = t; root.file = L[1] || ""; root.active = true; }
                else { root.active = false; root.elapsed = 0; }
            }
        }
    }
}
