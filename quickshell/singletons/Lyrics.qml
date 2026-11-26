pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Synced lyrics for the playing track from lrclib.net (only title, artist and length are sent).
// Cached in ~/.cache/ddglass/lyrics. Only does anything while `wanted` (the lock screen's song card sets it).
Singleton {
    id: root
    property bool wanted: false
    readonly property var player: Mpris.players.values.find(x => x.isPlaying) || Mpris.players.values.find(x => (x.trackTitle || "") !== "") || null
    readonly property string title: player ? (player.trackTitle || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    property var lines: []          // [{ t: seconds (-1 if unsynced), s: text }]
    property bool synced: false
    property string status: "idle"  // idle | loading | ok | none
    property real pos: 0
    property int active: -1

    function recompute() {
        if (!synced || lines.length === 0) { active = -1; return; }
        let a = -1;
        for (let i = 0; i < lines.length; i++) { if (lines[i].t <= pos + 0.2) a = i; else break; }
        active = a;
    }
    onPosChanged: recompute()
    onLinesChanged: recompute()

    function seek(t) {
        const p = player;
        if (!p || t < 0) return;
        if (p.canSeek && p.positionSupported) { p.position = t; pos = t; }
    }

    Timer {
        interval: 250; repeat: true; triggeredOnStart: true
        running: root.wanted && !!root.player && root.player.isPlaying
        onTriggered: { root.player.positionChanged(); root.pos = root.player.position; }
    }

    function parse(r) {
        const out = []; let synced = false;
        if (r.synced) {
            for (const ln of r.synced.split("\n")) {
                const m = ln.match(/^((?:\[\d+:\d+(?:[.:]\d+)?\])+)\s*(.*)$/);
                if (!m || m[2].trim() === "") continue;
                for (const ts of m[1].match(/\[\d+:\d+(?:[.:]\d+)?\]/g)) {
                    const q = ts.slice(1, -1).split(/[:.]/);
                    const frac = q[2] ? parseFloat("0." + q[2]) : 0;
                    out.push({ t: parseInt(q[0]) * 60 + parseInt(q[1]) + frac, s: m[2].trim() });
                }
            }
            out.sort((a, b) => a.t - b.t);
            synced = out.length > 0;
        }
        if (!synced && r.plain) {
            out.length = 0;
            for (const ln of r.plain.split("\n")) if (ln.trim() !== "") out.push({ t: -1, s: ln.trim() });
        }
        return { lines: out, synced };
    }

    property string reqKey: ""
    function reload() {
        fetch.running = false;
        lines = []; synced = false;
        if (!wanted || !Config.lockLyrics || title === "") { status = "idle"; return; }
        status = "loading";
        reqKey = title + "|" + artist;
        debounce.restart();
    }
    onWantedChanged: reload()
    onTitleChanged: reload()
    onArtistChanged: reload()
    Connections { target: Config; function onLockLyricsChanged() { root.reload(); } }

    Timer { id: debounce; interval: 350
        onTriggered: {
            fetch.command = ["sh", "-c", root.script, "sh", root.title, root.artist, String(Math.round(root.player ? root.player.length : 0))];
            fetch.running = true;
        } }
    readonly property string script: 'd="$HOME/.cache/ddglass/lyrics"; mkdir -p "$d"; k=$(printf %s "$1|$2" | sha1sum | cut -d" " -f1); f="$d/$k.json"; '
        + '[ -s "$f" ] && { cat "$f"; exit 0; }; UA="ddglass-lock/1.0"; '
        + 'r=$(curl -fsS --max-time 8 -A "$UA" -G "https://lrclib.net/api/get" --data-urlencode "track_name=$1" --data-urlencode "artist_name=$2" ${3:+--data-urlencode "duration=$3"} 2>/dev/null); '
        + '[ -z "$r" ] && r=$(curl -fsS --max-time 8 -A "$UA" -G "https://lrclib.net/api/search" --data-urlencode "q=$2 $1" 2>/dev/null | jq -c "([.[]|select(.syncedLyrics!=null)][0]) // .[0] // empty"); '
        + '[ -n "$r" ] && printf %s "$r" | jq -c "{synced:(.syncedLyrics//\\"\\"),plain:(.plainLyrics//\\"\\")}" | tee "$f"'
    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.reqKey !== root.title + "|" + root.artist) return;
                try {
                    const p = root.parse(JSON.parse(text));
                    root.lines = p.lines; root.synced = p.synced;
                    root.status = p.lines.length ? "ok" : "none";
                } catch (e) { root.status = "none"; }
            }
        }
    }
}
