//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "singletons"

ShellRoot {
    // Never hot-reload while the session is locked: a reload (any edit of the shell files)
    // destroys the lock surface without unlocking; Hyprland then says "lockscreen app died,
    // switch to another TTY" and only a power-off recovers.
    settings.watchFiles: !lockScreen.active

    // notchScreen: primary (first output) | all | <output name>. Falls back to the first output when the
    // named one is unplugged; an empty screen list (all outputs gone) simply leaves no notch until one returns.
    readonly property var notchScreens: {
        const s = Quickshell.screens;
        if (s.length === 0) return [];
        if (Config.notchScreen === "all") return s;
        const named = s.find(x => x.name === Config.notchScreen);
        return [named || s[0]];
    }
    Variants {
        model: notchScreens
        delegate: Component {
            Scope {
                id: scope
                required property var modelData
                Strut { modelData: scope.modelData }
                Island { screen: scope.modelData }
            }
        }
    }

    Lock { id: lockScreen }

    // settings app: not instantiated until opened, destroyed on close
    LazyLoader {
        id: settingsLoader
        active: false
        Settings { onDone: settingsLoader.active = false }
    }

    // ddai: screen cards, pointer ring and the hub (SUPER+P)
    // (loaded only while there is something to show, so idle costs no windows or items)
    LazyLoader { active: AiData.cards.length > 0; AiWidgets {} }
    LazyLoader { active: AiData.explainCards.length > 0; AiBoard {} }
    LazyLoader { active: AiData.pointers.length > 0; AiPointer {} }
    LazyLoader {
        id: hubLoader
        active: false
        AiHub { onDone: hubLoader.active = false }
    }

    IpcHandler {
        target: "ddglass"
        function hub(): void { hubLoader.active = !hubLoader.active; }
        function ping(): string { return "pong"; }
        function open(): void { Ui.pinned = true; }
        function close(): void { Ui.close(); }
        function toggle(): void { Ui.toggle(); }
        function home(): void { if (Ui.spotlight || Ui.walls || Ui.powerMenu || Ui.flashOn || Ui.osdOn || Date.now() - Ui.stamp < 900) return; Ui.openPage("home"); }
        function homeToggle(): void { Ui.openPage("home"); }
        function page(n: int): void { Ui.setPage(n); Ui.pinned = true; }
        function launcher(text: string): void { Ui.openSpotlight(text); }
        function wallpaper(): void { Ui.toggleWalls(); }
        function power(): void { Ui.togglePowerMenu(); }
        function sheet(name: string): void { Ui.setPage(Ui.pageNames.indexOf("controls")); Ui.sheet = name; Ui.pinned = true; }
        function settings(): void { settingsLoader.active = !settingsLoader.active; }
        function recSync(): void { Rec.sync(); }
        function ai(state: string, text: string): void { Ai.set(state, text); }
        function jarvis(state: string): void { Jarvis.set(state); }
        function jarvistext(who: string, text: string): void { Jarvis.text(who, text); }
        function emote(name: string, secs: real): void { Ai.emote(name, secs); }
        function rec(): void { Rec.toggle(); }
        function night(): void { Night.toggle(); }
        function toast(summary: string, body: string, icon: string): void { Notifs.push({ app: "", summary: summary, body: body, icon: icon }); }
        function media(): void { Ui.openPage("home"); }
        function lock(): void { lockScreen.lockNow(); }
        function lockscreen(): void { lockScreen.lockNow(); }
        function lockdemostop(): void { lockScreen.demo = false; }
        function lockdemo(text: string): void { lockScreen.demoPw = text; lockScreen.showDemo(); }
        function dnd(on: bool): void { Notifs.dnd = on; }
        function osd(kind: string): void { if (kind === "bright") { Brightness.refresh(); Ui.showOsd("bright", Brightness.value); } }
    }
}
