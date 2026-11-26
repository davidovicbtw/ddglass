pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    readonly property bool micMuted: source && source.audio ? source.audio.muted : false
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && !/\.monitor$/.test(n.name))
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isSink && n.isStream && n.audio)   // apps playing sound
    function setVolume(v) { if (sink && sink.audio) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)); } }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted; }
    function toggleMic() { if (source && source.audio) source.audio.muted = !source.audio.muted; }
    function setSink(n) { Pipewire.preferredDefaultAudioSink = n; }
    function setSource(n) { Pipewire.preferredDefaultAudioSource = n; }
    // "Alder Lake PCH-P High Definition Audio Controller Speaker" -> "Speaker"
    function name(n) {
        if (!n) return "";
        const d = n.description || n.nickname || n.name;
        const m = d.match(/Audio Controller (.+)$/);
        return m ? m[1] : d;
    }
    function appName(n) { return n ? (n.properties["application.name"] || n.description || n.name) : ""; }
    // bind every node we show so volume / mute / properties stay live (event driven, no polling)
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.audio && (!n.isStream || n.isSink)) }
}
