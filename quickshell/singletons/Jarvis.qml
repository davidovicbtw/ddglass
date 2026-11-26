pragma Singleton
import QtQuick
import Quickshell
// Jarvis (Mark-LVII) state + last exchange for the notch, pushed through `ddglass jarvis <STATE>` / `ddglass jarvistext <who> <text>`.
// state: off | LISTENING | SPEAKING | THINKING | SLEEPING | MUTED
Singleton {
    id: root
    property string state: "off"
    property string heard: ""      // what the user said (last turn)
    property string said: ""       // what Jarvis answered
    function set(s) { state = s || "off"; if (state === "off") { heard = ""; said = ""; } }
    function text(who, t) { if (who === "you") { heard = t; said = ""; } else said = t; }
    readonly property bool shown: state === "LISTENING" || state === "SPEAKING" || state === "THINKING" || state === "MUTED"
    readonly property color tint: state === "LISTENING" ? "#34d058" : state === "SPEAKING" ? "#3ea6ff" : state === "THINKING" ? "#ffb02e" : "#ff5a5a"
    readonly property string label: state === "LISTENING" ? "Dinliyor" : state === "SPEAKING" ? "Konuşuyor" : state === "THINKING" ? "Düşünüyor" : state === "MUTED" ? "Mikrofon kapalı" : ""
}
