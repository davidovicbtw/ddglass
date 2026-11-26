import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../singletons"

// Wallpaper changer: a search box and one row of wallpapers. Left/right browse, Enter applies, Esc closes.
Item {
    id: root
    property var all: []   // [{path, tags}]
    readonly property var files: refilterList(all, filter)
    readonly property var alias: ({ "kırmızı": "red", "kirmizi": "red", "turuncu": "orange", "sarı": "yellow", "sari": "yellow", "yeşil": "green", "yesil": "green", "turkuaz": "cyan", "mavi": "blue", "mor": "purple", "pembe": "pink", "kahverengi": "brown", "kahve": "brown", "siyah": "black", "gri": "gray", "beyaz": "white", "koyu": "dark", "açık": "light", "acik": "light" })
    property string current: ""
    property string filter: ""
    property var thumbs: ({})
    property bool settled: true

    Process {
        command: ["bash", "-c", "d=\"" + Config.wallDir + "\"; d=\"${d/#\\~/$HOME}\"; echo \"$d\"; $HOME/.local/bin/ddglass-walls \"$d\""]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const L = text.split("\n").filter(x => x);
                L.shift();
                const th = {};
                root.all = L.map(l => { const c = l.split("\t"); th[c[0]] = c[1]; return { path: c[0], tags: (c[2] || "").split(" ").filter(t => t !== "") }; });
                root.thumbs = th;
                root.jumpToCurrent();
            }
        }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/ddglass/wallpaper"
        printErrors: false
        onLoaded: root.current = text().trim()
    }
    Process { id: apply }
    Timer { id: settleT; interval: 60; onTriggered: root.settled = true }

    function nameOf(f) { return f ? f.split("/").pop().replace(/\.[^.]+$/, "") : ""; }
    function refilterList(list, q) {
        const words = q.toLowerCase().split(/\s+/).filter(w => w !== "").map(w => alias[w] || w);
        if (words.length === 0) return list.map(e => e.path);
        return list.filter(e => {
            const name = nameOf(e.path).toLowerCase();
            return words.every(w => name.indexOf(w) >= 0 || e.tags.some(t => t.indexOf(w) === 0));
        }).map(e => e.path);
    }
    function jumpTo(i) { settled = false; strip.currentIndex = Math.max(0, i); settleT.restart(); }
    function jumpToCurrent() { const i = files.indexOf(current); jumpTo(i >= 0 ? i : 0); }
    onFilesChanged: jumpTo(0)
    onVisibleChanged: if (visible) { field.text = ""; field.forceActiveFocus(); jumpToCurrent(); Qt.callLater(jumpToCurrent); }
    function setWall(i) {
        if (i < 0 || i >= files.length) return;
        const p = files[i];
        current = p;
        apply.command = ["sh", "-c", 'awww img "$1" --transition-type "$2" --transition-pos center --transition-duration "$3" --transition-fps 60 --transition-bezier .22,1,.36,1 && mkdir -p ~/.config/ddglass && printf %s "$1" > ~/.config/ddglass/wallpaper', "sh", p, Config.wallTransition, String(Config.wallDuration)];
        apply.running = true;
        Ui.close();
    }

    // search: invisible until you type, then a small centred pill
    Rectangle {
        id: pill
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        height: 28; radius: 14
        width: Math.max(60, field.contentWidth + 32)
        color: Qt.rgba(1, 1, 1, 0.09)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
        visible: field.text.length > 0
        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }
    TextInput {
        id: field
        anchors.centerIn: pill
        width: Math.min(root.width - 60, Math.max(contentWidth, 1))
        horizontalAlignment: TextInput.AlignHCenter
        color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.letterSpacing: 0.4
        cursorVisible: text !== ""
        selectionColor: Theme.accent; selectedTextColor: Theme.accentText
        focus: true
        onTextChanged: root.filter = text
        Keys.onPressed: ev => {
            if (ev.key === Qt.Key_Left) { strip.currentIndex = Math.max(0, strip.currentIndex - 1); ev.accepted = true; }
            else if (ev.key === Qt.Key_Right) { strip.currentIndex = Math.min(strip.count - 1, strip.currentIndex + 1); ev.accepted = true; }
            else if (ev.key === Qt.Key_Home) { strip.currentIndex = 0; ev.accepted = true; }
            else if (ev.key === Qt.Key_End) { strip.currentIndex = strip.count - 1; ev.accepted = true; }
        }
        Keys.onReturnPressed: root.setWall(strip.currentIndex)
        Keys.onEnterPressed: root.setWall(strip.currentIndex)
        Keys.onEscapePressed: { if (text !== "") text = ""; else Ui.close(); }
    }
    Component.onCompleted: field.forceActiveFocus()

    ListView {
        id: strip
        readonly property real cardW: Math.min(height * 1.75, width * 0.4)
        anchors { left: parent.left; right: parent.right; top: pill.bottom; topMargin: 10; bottom: parent.bottom }
        orientation: ListView.Horizontal
        model: root.files
        currentIndex: 0
        cacheBuffer: 1200
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: (width - cardW) / 2
        preferredHighlightEnd: (width + cardW) / 2
        highlightMoveDuration: root.settled ? 260 : 0
        highlightMoveVelocity: -1
        boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: dl
            required property int index
            required property string modelData
            readonly property bool cur: index === strip.currentIndex
            width: strip.cardW; height: strip.height
            Rectangle {
                id: card
                anchors { fill: parent; margins: 8 }
                radius: 14; color: Theme.card
                opacity: cur ? 1 : 0.5
                scale: cur ? 1 : 0.88
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 180 } }
                border.width: cur ? 2 : 0; border.color: Theme.accent
                Rectangle { id: msk; anchors { fill: parent; margins: 2 } radius: 12; visible: false; layer.enabled: true }
                Image {
                    anchors { fill: parent; margins: 2 }
                    source: "file://" + (root.thumbs[modelData] || modelData)
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(640, 360); asynchronous: true; cache: true
                    layer.enabled: true
                    layer.effect: MultiEffect { maskEnabled: true; maskSource: msk }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (cur) root.setWall(index); else strip.currentIndex = index; } }
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: ev => {
                const d = ev.angleDelta.y !== 0 ? ev.angleDelta.y : ev.angleDelta.x;
                if (d < 0) strip.currentIndex = Math.min(strip.count - 1, strip.currentIndex + 1);
                else if (d > 0) strip.currentIndex = Math.max(0, strip.currentIndex - 1);
            }
        }
    }
}
