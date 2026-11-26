pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// Removable media without udiskie: `udisksctl monitor` is the event source (no polling),
// each event re-reads lsblk. New filesystems are mounted (Config.automount) and toasted; eject() unmounts + powers off.
Singleton {
    id: root
    property var list: []               // {path, disk, label, size, mount}
    property bool primed: false         // first scan done: no toasts for what was already plugged in
    readonly property int mounted: list.filter(d => d.mount !== "").length
    function refresh() { scan.running = true; }
    function eject(d) {
        ej.dev = d;
        ej.command = ["sh", "-c", 'udisksctl unmount -b "$1" --no-user-interaction && { udisksctl power-off -b "$2" --no-user-interaction 2>/dev/null; true; }', "sh", d.path, d.disk];
        ej.running = true;
    }
    function open(d) { if (d.mount) Quickshell.execDetached(["xdg-open", d.mount]); }

    Process {
        id: mon
        running: true
        command: ["udisksctl", "monitor"]
        stdout: SplitParser { onRead: line => { if (/Added|Removed|Properties Changed/.test(line)) debounce.restart(); } }
    }
    Timer { id: debounce; interval: 700; onTriggered: scan.running = true }
    Process {
        id: scan
        running: true
        command: ["lsblk", "-J", "-o", "PATH,PKNAME,LABEL,SIZE,FSTYPE,MOUNTPOINT,HOTPLUG,TYPE"]
        stdout: StdioCollector {
            onStreamFinished: {
                let rows = [];
                try {
                    const walk = n => { rows.push(n); (n.children || []).forEach(walk); };
                    (JSON.parse(text).blockdevices || []).forEach(walk);
                } catch (e) { return; }
                const out = [];
                for (const n of rows) {
                    if (!n.hotplug || !n.fstype || n.type === "rom" && !n.label) continue;
                    out.push({ path: n.path, disk: n.pkname ? "/dev/" + n.pkname : n.path, label: n.label || n.path.split("/").pop(), size: n.size || "", mount: n.mountpoint || "" });
                }
                const before = root.list;
                if (root.primed) {
                    for (const d of out) {
                        const old = before.find(o => o.path === d.path);
                        if (!old && !d.mount && Config.automount) { mnt.command = ["udisksctl", "mount", "-b", d.path, "--no-user-interaction"]; mnt.running = true; }
                        if (d.mount && (!old || !old.mount)) { Notifs.push({ app: "Drives", summary: d.label + " mounted", body: d.size + "  ·  " + d.mount, icon: Quickshell.iconPath("drive-removable-media", true) }); Sounds.play("device-added"); }
                    }
                    for (const o of before) if (!out.find(d => d.path === o.path)) { Notifs.push({ app: "Drives", summary: o.label + " removed", body: "", icon: Quickshell.iconPath("drive-removable-media", true) }); Sounds.play("device-removed"); }
                }
                root.list = out;
                root.primed = true;
            }
        }
    }
    Process { id: mnt; onExited: debounce.restart() }
    Process {
        id: ej
        property var dev: null
        stderr: StdioCollector { id: ejErr }
        onExited: code => {
            if (code !== 0) Notifs.push({ app: "Drives", summary: "Could not eject " + (dev ? dev.label : ""), body: ejErr.text.trim().split("\n")[0], icon: "", critical: true });
            debounce.restart();
        }
    }
}
