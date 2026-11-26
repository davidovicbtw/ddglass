import QtQuick
import QtQuick.Effects
import Quickshell.Services.Mpris
import "singletons"

// Lock screen song card: cover, title, artist, controls. Tap the card and it opens into Apple Music style
// synced lyrics: the current line is big and bright, the rest blur out; tap a line to jump there.
Item {
    id: m
    required property var core
    readonly property var player: Lyrics.player
    property bool open: false
    readonly property bool canLyrics: Config.lockLyrics
    readonly property bool shown: Config.lockMusic && !!player && (player.isPlaying || open)
    readonly property real fullH: Math.min(core.height * 0.42, 430)

    Component.onCompleted: Lyrics.wanted = true
    Component.onDestruction: Lyrics.wanted = false

    width: 420
    height: open ? fullH : 76
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 122 }
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: 460; easing.type: Easing.OutQuint } }
    // a track that stops closes the lyrics again
    onShownChanged: if (!shown) open = false

    Rectangle {
        anchors.fill: parent
        radius: 30
        color: Qt.rgba(0.07, 0.07, 0.09, m.open ? 0.62 : 0.5)
        border.color: Qt.rgba(1, 1, 1, 0.14); border.width: 1
        Behavior on color { ColorAnimation { duration: 300 } }
    }

    // ---- header (always visible)
    Item {
        id: head
        width: parent.width; height: 76
        MouseArea {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: ctl.left }
            enabled: m.canLyrics; cursorShape: m.canLyrics ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: m.open = !m.open
        }
        Rectangle {
            id: art
            x: 14; anchors.verticalCenter: parent.verticalCenter
            width: 52; height: 52; radius: 12; color: Qt.rgba(1, 1, 1, 0.08); clip: true
            Image { anchors.fill: parent; source: m.player ? m.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(128, 128); visible: status === Image.Ready }
            Text { anchors.centerIn: parent; text: "\uf001"; color: Theme.dim; font.family: Theme.icons; font.pixelSize: 18; visible: !m.player || m.player.trackArtUrl === "" }
        }
        Column {
            anchors { left: art.right; leftMargin: 12; right: ctl.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text { width: parent.width; elide: Text.ElideRight; text: m.player ? (m.player.trackTitle || "Unknown") : ""
                color: "white"; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold }
            Text { width: parent.width; elide: Text.ElideRight; text: m.player ? (m.player.trackArtist || m.player.identity) : ""
                color: Qt.rgba(1, 1, 1, 0.6); font.family: Theme.font; font.pixelSize: 13 }
        }
        Row {
            id: ctl
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            spacing: 4
            Repeater {
                model: ["\uf048", m.player && m.player.isPlaying ? "\uf04c" : "\uf04b", "\uf051"]
                Rectangle {
                    required property int index
                    required property string modelData
                    width: 34; height: 34; radius: 17
                    color: bma.pressed ? Qt.rgba(1, 1, 1, 0.22) : bma.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Text { anchors.centerIn: parent; text: parent.modelData; color: "white"; font.family: Theme.icons; font.pixelSize: index === 1 ? 17 : 14 }
                    MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (!m.player) return; if (index === 0) m.player.previous(); else if (index === 1) m.player.togglePlaying(); else m.player.next(); } }
                }
            }
        }
        // thin progress line
        Rectangle {
            x: 14; width: parent.width - 28; height: 2; radius: 1; y: parent.height - 4
            color: Qt.rgba(1, 1, 1, 0.12); opacity: m.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Rectangle { height: parent.height; radius: 1; color: "white"
                width: m.player && m.player.length > 0 ? parent.width * Math.min(1, Lyrics.pos / m.player.length) : 0 }
        }
    }

    // ---- lyrics
    Item {
        id: lyr
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; bottomMargin: 10 }
        opacity: m.open ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: m.open ? 380 : 120 } }

        Text {
            anchors.centerIn: parent; visible: Lyrics.status !== "ok"
            text: Lyrics.status === "loading" ? "Finding lyrics…" : Lyrics.status === "none" ? "No lyrics found" : ""
            color: Qt.rgba(1, 1, 1, 0.5); font.family: Theme.font; font.pixelSize: 15
        }

        ListView {
            id: lv
            anchors.fill: parent
            visible: Lyrics.status === "ok"
            model: Lyrics.lines
            clip: true
            interactive: !Lyrics.synced
            highlightRangeMode: Lyrics.synced ? ListView.StrictlyEnforceRange : ListView.NoHighlight
            preferredHighlightBegin: height * 0.34
            preferredHighlightEnd: height * 0.34 + 40
            highlightMoveDuration: 620
            highlightMoveVelocity: -1
            cacheBuffer: 400
            header: Item { height: 8 }
            footer: Item { height: lv.height * 0.6 }
            currentIndex: Math.max(0, Lyrics.active)
            delegate: Item {
                id: row
                required property int index
                required property var modelData
                readonly property int dist: Lyrics.synced ? Math.abs(index - Math.max(0, Lyrics.active)) : 0
                readonly property bool cur: Lyrics.synced && index === Lyrics.active
                property real pulse: 1
                width: lv.width; height: tx.implicitHeight + 16
                // lines near the top/bottom edge fade out
                readonly property real rel: y - lv.contentY
                readonly property real edge: Math.max(0, Math.min(1, Math.min(rel + 10, lv.height - rel - height + 30) / 46))
                opacity: (Lyrics.synced ? (cur ? 1 : Math.max(0.16, 0.5 - dist * 0.09)) : 0.85) * edge
                Behavior on opacity { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
                Item {
                    id: wrap
                    anchors.fill: parent
                    transformOrigin: Item.Left
                    scale: (row.cur || !Lyrics.synced ? 1 : 0.86) * row.pulse
                    Behavior on scale { NumberAnimation { duration: 460; easing.type: Easing.OutCubic } }
                    layer.enabled: Lyrics.synced && !row.cur && row.dist < 7
                    layer.effect: MultiEffect { blurEnabled: true; blurMax: 20; blur: Math.min(1, 0.22 + row.dist * 0.2) }
                    Text {
                        id: tx
                        x: 22; y: 8; width: parent.width - 44
                        wrapMode: Text.WordWrap
                        text: row.modelData.s
                        color: "white"
                        font.family: Theme.font; font.pixelSize: 24; font.weight: Font.Bold
                    }
                }
                MouseArea {
                    anchors.fill: parent; enabled: Lyrics.synced && row.modelData.t >= 0; cursorShape: Qt.PointingHandCursor
                    onClicked: { Lyrics.seek(row.modelData.t); pop.restart(); }
                }
                // Apple style tap: the line pops, then everything glides to it
                SequentialAnimation { id: pop
                    NumberAnimation { target: row; property: "pulse"; to: 1.07; duration: 110; easing.type: Easing.OutQuad }
                    NumberAnimation { target: row; property: "pulse"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2 } }
            }
        }
    }
}
