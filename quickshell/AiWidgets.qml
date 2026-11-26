import QtQuick
import Quickshell
import Quickshell.Wayland
import "singletons"

// Visual cards the assistant puts on the screen (top right): reminders with a live countdown, alerts, notes, checklists, charts, timers.
PanelWindow {
    id: win
    visible: AiData.cards.length > 0
    anchors { top: true; right: true }
    margins { top: 54; right: AiData.explainCards.length > 0 ? 410 : 16 }
    implicitWidth: 340
    implicitHeight: Math.max(1, col.height + 8)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "ddglass-aiwidgets"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    function fmt(sec) {
        sec = Math.max(0, Math.round(sec));
        const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), s = sec % 60;
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s).padStart(2, "0");
    }

    Column {
        id: col
        width: 330
        spacing: 10
        Repeater {
            model: AiData.cards
            Rectangle {
                id: card
                required property var modelData
                readonly property var d: modelData
                readonly property string t: d.type === "widget" ? d.kind : d.type
                width: 330
                height: body.implicitHeight + 28
                radius: 20
                color: Qt.rgba(0.04, 0.04, 0.05, 0.94)
                border.width: 1
                border.color: t === "alert" ? Theme.accent : Qt.rgba(1, 1, 1, 0.10)
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                SequentialAnimation on border.color {
                    running: card.t === "alert"; loops: Animation.Infinite
                    ColorAnimation { to: Qt.rgba(1, 1, 1, 0.10); duration: 700 }
                    ColorAnimation { to: Theme.accent; duration: 700 }
                }

                Column {
                    id: body
                    x: 18; y: 14; width: parent.width - 36
                    spacing: 8
                    Item {
                        width: parent.width; height: 20
                        Text {
                            width: parent.width - 28; elide: Text.ElideRight
                            text: card.t === "alert" ? "⏰  Hatırlatıcı" : card.t === "reminder" ? "Hatırlatıcı" : (card.d.title || "")
                            color: Theme.dim; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium
                        }
                        Text {
                            anchors.right: parent.right; text: "✕"; color: closeMa.containsMouse ? Theme.fg : Theme.dim; font.pixelSize: 13
                            MouseArea {
                                id: closeMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (card.t === "alert") AiData.dismissAlert(card.d.id);
                                    else if (card.t === "reminder") AiData.run(["reminder-del", card.d.id]);
                                    else AiData.run(["widget-del", card.d.id]);
                                }
                            }
                        }
                    }

                    // reminder: live countdown + progress
                    Text { visible: card.t === "reminder"; text: win.fmt(card.d.at - AiData.now); color: Theme.fg; font.family: Theme.mono; font.pixelSize: 30; font.weight: Font.Medium }
                    Rectangle {
                        visible: card.t === "reminder"; width: parent.width; height: 4; radius: 2; color: Theme.card
                        Rectangle { height: parent.height; radius: 2; color: Theme.accent; width: parent.width * Math.max(0, Math.min(1, (AiData.now - card.d.created) / Math.max(1, card.d.at - card.d.created))) }
                    }
                    Text { visible: card.t === "reminder"; width: parent.width; text: card.d.text; wrapMode: Text.Wrap; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14 }

                    // alert
                    Text { visible: card.t === "alert"; width: parent.width; text: card.d.text; wrapMode: Text.Wrap; color: Theme.fg; font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Medium }
                    Rectangle {
                        visible: card.t === "alert"; width: 90; height: 30; radius: 15; color: Theme.accent
                        Text { anchors.centerIn: parent; text: "Tamam"; color: Theme.accentText; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: AiData.dismissAlert(card.d.id) }
                    }

                    // note
                    Text { visible: card.t === "note"; width: parent.width; text: card.d.text || ""; textFormat: Text.MarkdownText; wrapMode: Text.Wrap; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14; lineHeight: 1.15 }

                    // checklist
                    Column {
                        visible: card.t === "checklist"; width: parent.width; spacing: 6
                        Repeater { model: card.t === "checklist" ? (card.d.items || []) : []
                            Row { spacing: 8
                                Rectangle { width: 14; height: 14; radius: 4; color: "transparent"; border.width: 1.5; border.color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData; width: 270; wrapMode: Text.Wrap; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14 }
                            }
                        }
                    }

                    // chart (horizontal bars)
                    Column {
                        visible: card.t === "chart"; width: parent.width; spacing: 7
                        Repeater { model: card.t === "chart" ? (card.d.labels || []) : []
                            Item {
                                readonly property real v: (card.d.values || [])[index] || 0
                                readonly property real mx: Math.max.apply(null, (card.d.values || [1]).concat([1e-9]))
                                width: parent.width; height: 22
                                Text { text: modelData; width: 82; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; color: Theme.dim; font.family: Theme.font; font.pixelSize: 12 }
                                Rectangle { x: 88; height: 12; radius: 6; anchors.verticalCenter: parent.verticalCenter; color: Theme.accent; width: Math.max(4, (parent.width - 88 - 44) * parent.v / parent.mx)
                                    Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } } }
                                Text { anchors.right: parent.right; text: parent.v; anchors.verticalCenter: parent.verticalCenter; color: Theme.fg; font.family: Theme.mono; font.pixelSize: 11 }
                            }
                        }
                    }

                    // timer
                    Text { visible: card.t === "timer"; text: win.fmt(card.d.until - AiData.now); color: Theme.fg; font.family: Theme.mono; font.pixelSize: 30; font.weight: Font.Medium }
                    Rectangle {
                        visible: card.t === "timer"; width: parent.width; height: 4; radius: 2; color: Theme.card
                        Rectangle { height: parent.height; radius: 2; color: Theme.accent; width: parent.width * Math.max(0, Math.min(1, (card.d.until - AiData.now) / Math.max(1, card.d.total || 60))) }
                    }
                }
            }
        }
    }
}
