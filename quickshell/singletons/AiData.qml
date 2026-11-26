pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// What the assistant keeps on disk (~/.local/state/ddai): on-screen cards, reminders and tasks, jobs (running / finished),
// the chat history and the action log. The `ddai` script writes them, the screen cards and the hub (SUPER+P) show them.
Singleton {
    id: root
    readonly property string dir: Quickshell.env("HOME") + "/.local/state/ddai/"
    readonly property string ddai: Quickshell.env("HOME") + "/.local/bin/ddai"
    property var widgets: []
    property var reminders: []
    property var jobs: []
    property var allChat: []
    property var sessions: []
    property string sid: "main"
    readonly property var chat: allChat.filter(c => (c.sid || "main") === sid)
    function clearScreen() { alerts = []; run(["cards-clear"]); }
    property var actions: []
    property double now: Date.now() / 1000
    property var alerts: []
    property var fired: ({})
    property bool hubOpen: false

    function parse(t, d) { try { return JSON.parse(t); } catch (e) { return d; } }
    function run(args) { Quickshell.execDetached([ddai].concat(args)); }

    // ---- cards shown in the corner of the screen
    readonly property var cards: {
        const n = now, out = [];
        for (const a of alerts) out.push({ type: "alert", id: a.id, text: a.text });
        for (const r of reminders) if (r.kind === "reminder" && !r.done && r.at && r.at > n) out.push({ type: "reminder", id: r.id, text: r.text, at: r.at, created: r.created });
        for (const w of widgets) if (w.kind !== "pointer" && w.kind !== "explain" && (!w.until || w.until > n)) out.push(Object.assign({ type: "widget" }, w));
        return out;
    }
    readonly property var explainCards: widgets.filter(w => w.kind === "explain" && (!w.until || w.until > now))
    readonly property var pointers: widgets.filter(w => w.kind === "pointer" && w.until > now)
    readonly property bool ticking: reminders.some(r => r.kind === "reminder" && !r.done && r.at) || widgets.some(w => w.until > now) || alerts.length > 0

    function dismissAlert(id) { alerts = alerts.filter(a => a.id !== id); }
    function checkDue() {
        for (const r of reminders) {
            if (r.kind === "reminder" && !r.done && r.at && r.at <= now && !fired[r.id]) {
                fired[r.id] = true;
                alerts = alerts.concat([{ id: r.id, text: r.text }]);
                Sounds.play("alarm-clock-elapsed");
                Quickshell.execDetached(["notify-send", "-a", "ddai", "-u", "critical", "⏰ " + r.text, "Hatırlatıcı"]);
                run(["fired", r.id]);
            }
        }
    }

    Process { running: true; command: ["sh", "-c", "mkdir -p '" + root.dir + "'; for f in widgets reminders; do [ -f '" + root.dir + "'$f.json ] || echo '[]' > '" + root.dir + "'$f.json; done; [ -f '" + root.dir + "'jobs.json ] || echo '{}' > '" + root.dir + "'jobs.json; touch '" + root.dir + "'chat.jsonl '" + root.dir + "'actions.log"] }

    FileView { id: fW; path: root.dir + "widgets.json"; printErrors: false; watchChanges: true; onFileChanged: reload(); onLoaded: root.widgets = root.parse(text(), root.widgets) }
    FileView { id: fR; path: root.dir + "reminders.json"; printErrors: false; watchChanges: true; onFileChanged: reload(); onLoaded: { root.reminders = root.parse(text(), root.reminders); root.checkDue(); } }
    FileView { id: fJ; path: root.dir + "jobs.json"; printErrors: false; watchChanges: true; onFileChanged: reload()
        onLoaded: { const d = root.parse(text(), {}); root.jobs = Object.keys(d).map(k => d[k]).sort((a, b) => b.t0 - a.t0); } }
    FileView { id: fC; path: root.dir + "chat.jsonl"; printErrors: false; watchChanges: true; onFileChanged: reload()
        onLoaded: root.allChat = text().split("\n").filter(l => l).map(l => root.parse(l, null)).filter(x => x).sort((a, b) => a.t - b.t).slice(-200) }
    FileView { id: fS; path: root.dir + "sessions.json"; printErrors: false; watchChanges: true; onFileChanged: reload()
        onLoaded: { const d = root.parse(text(), {}); root.sessions = d.list && d.list.length ? d.list : [{ id: "main", title: "Sohbet", t: 0 }]; root.sid = d.current || "main"; } }
    FileView { id: fA; path: root.dir + "actions.log"; printErrors: false; watchChanges: true; onFileChanged: reload()
        onLoaded: root.actions = text().split("\n").filter(l => l).slice(-120).reverse().map(l => { const m = l.match(/^(\S+ \S+) (\S+) (.*)$/); return m ? { t: m[1], tool: m[2], args: m[3] } : { t: "", tool: "", args: l }; }) }

    // safety net in case a file watcher misses an atomic replace; also drives the countdowns
    Timer { interval: 1000; repeat: true; running: root.ticking || root.hubOpen; onTriggered: { root.now = Date.now() / 1000; root.checkDue(); } }
    Timer { interval: 3000; repeat: true; running: root.ticking || root.hubOpen; onTriggered: { fW.reload(); fR.reload(); fJ.reload(); if (root.hubOpen) { fC.reload(); fA.reload(); fS.reload(); } } }
}
