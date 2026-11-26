import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../singletons"

// compact hover card: now playing on the left, time and the week on the right
Item {
    id: root
    property bool ownsWheel: false
    readonly property var player: Mpris.players.values.find(x => x.isPlaying) || Mpris.players.values[0] || null
    readonly property bool playing: !!player && player.isPlaying
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property date today: clk.date
    readonly property var week: {
        const t = root.today, dow = (t.getDay() + 6) % 7, out = [];
        for (let i = 0; i < 7; i++) { const d = new Date(t.getFullYear(), t.getMonth(), t.getDate() - dow + i); out.push({ n: d.getDate(), l: ["M", "T", "W", "T", "F", "S", "S"][i], now: i === dow }); }
        return out;
    }

    // ---- now playing
    Rectangle {
        id: art
        width: 64; height: 64; radius: 12; color: Theme.card; clip: true
        anchors.verticalCenter: parent.verticalCenter
        Image { anchors.fill: parent; source: root.player ? root.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready; sourceSize: Qt.size(128, 128) }
        Text { anchors.centerIn: parent; text: ""; color: Theme.dim; font.family: Theme.icons; font.pixelSize: 20; visible: !root.player }
    }
    Column {
        anchors { left: art.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
        width: 150
        spacing: 1
        Text { width: parent.width; elide: Text.ElideRight; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
            text: root.player ? (root.player.trackTitle || root.player.identity || "Unknown") : "Nothing playing" }
        Text { width: parent.width; elide: Text.ElideRight; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
            text: root.player ? (root.player.trackArtist || "") : "—" }
        Item { width: 1; height: 8 }
        Row {
            spacing: 18
            Repeater {
                model: [0, 1, 2]
                Item {
                    required property int modelData
                    width: 16; height: 18
                    Text { anchors.centerIn: parent; font.family: Theme.icons; font.pixelSize: 11
                        color: root.player ? (ma.containsMouse ? Theme.accent : Theme.fg) : Qt.rgba(1, 1, 1, 0.25)
                        text: parent.modelData === 0 ? "" : parent.modelData === 2 ? "" : (root.playing ? "" : "") }
                    MouseArea { id: ma; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                        onClicked: { if (!root.player) return; const a = parent.modelData; if (a === 0) root.player.previous(); else if (a === 1) root.player.togglePlaying(); else root.player.next(); } }
                }
            }
        }
    }

    // ---- time and week
    Column {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 6
        Text {
            anchors.right: parent.right
            text: Qt.formatTime(root.today, Config.clock24 ? "HH:mm" : "h:mm")
            color: Theme.fg; font.family: Theme.mono; font.pixelSize: 22; font.weight: Font.Medium
        }
        Row {
            spacing: 2
            Repeater {
                model: root.week
                Item {
                    required property var modelData
                    width: 22; height: 30
                    Rectangle { anchors.fill: parent; radius: 8; color: modelData.now ? Theme.fg : "transparent" }
                    Column {
                        anchors.centerIn: parent; spacing: 1
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.l; font.family: Theme.mono; font.pixelSize: 8
                            color: modelData.now ? Theme.accentText : Theme.dim }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.n; font.family: Theme.mono; font.pixelSize: 11; font.weight: modelData.now ? Font.Bold : Font.Normal
                            color: modelData.now ? Theme.accentText : Theme.fg }
                    }
                }
            }
        }
    }

    // way into the controls page (scrolling or Tab works too)
    Text {
        anchors { right: parent.right; rightMargin: -10; top: parent.top; topMargin: -14 }
        text: "\uf1de"; color: gma.containsMouse ? Theme.fg : Qt.rgba(1, 1, 1, 0.3); font.family: Theme.icons; font.pixelSize: 10
        MouseArea { id: gma; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onClicked: Ui.setPage(1) }
    }
}
