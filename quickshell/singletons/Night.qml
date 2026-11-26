pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// Night light (hyprsunset) through the `ddglass-night` script. No polling: refreshed when Controls opens and after a toggle.
Singleton {
    id: root
    property bool available: false
    property bool on: false
    function refresh() { st.running = true; }
    function toggle() { tg.running = true; }
    Process {
        id: st
        running: true
        command: ["sh", "-c", "$HOME/.local/bin/ddglass-night status"]
        stdout: StdioCollector { onStreamFinished: { const s = text.trim(); root.available = s !== "missing" && s !== ""; root.on = s === "on"; } }
    }
    Process {
        id: tg
        command: ["sh", "-c", "$HOME/.local/bin/ddglass-night toggle"]
        onExited: st.running = true
    }
}
