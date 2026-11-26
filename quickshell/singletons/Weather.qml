pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// Weather from Open-Meteo through `ddglass-weather` (cached, refreshed every 30 min, offline safe).
// Nothing runs while Config.weatherCity is empty.
Singleton {
    id: root
    readonly property bool enabled: Config.weatherCity.trim() !== ""
    property bool ready: false
    property bool stale: false
    property string error: ""
    property string name: ""
    property int temp: 0
    property int hi: 0
    property int lo: 0
    property int code: 0
    property bool day: true
    readonly property string unit: Config.weatherUnit === "F" ? "F" : "C"
    readonly property string glyph: {
        const c = code;
        if (c === 0) return day ? "" : "";
        if (c <= 2) return day ? "" : "";
        if (c === 3) return "";
        if (c === 45 || c === 48) return "";
        if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82)) return "";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "";
        if (c >= 95) return "";
        return "";
    }
    readonly property string text: {
        const c = code;
        if (c === 0) return "Clear";
        if (c <= 2) return "Partly cloudy";
        if (c === 3) return "Cloudy";
        if (c === 45 || c === 48) return "Fog";
        if (c >= 51 && c <= 57) return "Drizzle";
        if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82)) return "Rain";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "Snow";
        if (c >= 95) return "Thunderstorm";
        return "Cloudy";
    }
    function refresh() { if (enabled && !proc.running) proc.running = true; }
    onEnabledChanged: { if (enabled) refresh(); else ready = false; }
    Connections { target: Config; function onWeatherCityChanged() { root.ready = false; proc.running = false; refreshSoon.restart(); } function onWeatherUnitChanged() { refreshSoon.restart(); } }
    Timer { id: refreshSoon; interval: 400; onTriggered: root.refresh() }
    Timer { interval: 30 * 60 * 1000; running: root.enabled; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Process {
        id: proc
        command: [Quickshell.env("HOME") + "/.local/bin/ddglass-weather", Config.weatherCity, Config.weatherUnit]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text.trim().split("\n").pop());
                    if (d.ok) { root.name = d.name; root.temp = d.temp; root.hi = d.hi; root.lo = d.lo; root.code = d.code; root.day = d.day; root.stale = d.stale; root.error = ""; root.ready = true; }
                    else { root.error = d.error; if (d.error !== "offline") root.ready = false; }
                } catch (e) { root.error = "offline"; }
            }
        }
    }
}
