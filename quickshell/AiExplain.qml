import QtQuick
import Quickshell
import Quickshell.Wayland
import "singletons"

// Temporary explanation cards the assistant draws while it talks (tool explain_visually): card, list, steps, flow, table,
// timeline, bars, graph, stat, photo. They come from ~/.local/state/ddai/widgets.json (kind "explain"), fade out after
// the card lifetime (settings: ddai > Card lifetime) and can be closed with the cross.
PanelWindow {
    id: win
    visible: AiData.explainCards.length > 0
    anchors { top: true; right: true }
    margins { top: 54; right: 16 }
    implicitWidth: 390
    implicitHeight: Math.max(1, Math.min(col.height + 8, (screen ? screen.height : 1000) - 80))
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "ddglass-aiexplain"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property color okColor: "#6ee7a8"
    readonly property color warmColor: "#ffb86b"

    Column {
        id: col
        width: 380
        spacing: 10
        Repeater {
            model: AiData.explainCards
            Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property var d: modelData
                readonly property string t: d.ctype || "card"
                width: 380
                height: body.implicitHeight + 32
                radius: 22
                color: Qt.rgba(0.04, 0.04, 0.05, 0.95)
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.11)
                opacity: 0
                transform: [
                    Scale { id: sc; origin.x: card.width; origin.y: 0; xScale: 0.92; yScale: 0.92
                        Behavior on xScale { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                        Behavior on yScale { NumberAnimation { duration: 420; easing.type: Easing.OutBack } } },
                    Translate { id: tr; x: 40; Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } } }
                ]
                Component.onCompleted: { opacity = 1; sc.xScale = 1; sc.yScale = 1; tr.x = 0; }
                Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

                Column {
                    id: body
                    x: 20; y: 16; width: parent.width - 40
                    spacing: 10

                    // header: heading + close
                    Item {
                        width: parent.width; height: Math.max(20, head.implicitHeight)
                        visible: head.text !== ""
                        Text {
                            id: head
                            width: parent.width - 30; wrapMode: Text.Wrap
                            text: card.d.heading || ""
                            color: Theme.fg; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.right: parent.right; text: "✕"; color: xMa.containsMouse ? Theme.fg : Theme.dim; font.pixelSize: 13
                            MouseArea { id: xMa; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: AiData.run(["widget-del", card.d.id]) }
                        }
                    }
                    // no heading: still a close button
                    Item {
                        width: parent.width; height: 14; visible: head.text === ""
                        Text {
                            anchors.right: parent.right; text: "✕"; color: x2.containsMouse ? Theme.fg : Theme.dim; font.pixelSize: 13
                            MouseArea { id: x2; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: AiData.run(["widget-del", card.d.id]) }
                        }
                    }

                    // ---- card / photo caption
                    Text {
                        visible: (card.t === "card" || card.t === "photo") && text !== ""
                        width: parent.width; text: card.d.text || ""; textFormat: Text.MarkdownText; wrapMode: Text.Wrap
                        color: card.t === "photo" ? Theme.dim : Theme.fg; font.family: Theme.font; font.pixelSize: card.t === "photo" ? 12 : 14; lineHeight: 1.18
                    }

                    // ---- photo
                    Rectangle {
                        visible: card.t === "photo" && !!card.d.image
                        width: parent.width; height: 200; radius: 14; color: Theme.card; clip: true
                        Image {
                            anchors.fill: parent; source: card.d.image ? "file://" + card.d.image : ""
                            fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 400 } }
                        }
                    }

                    // ---- list
                    Column {
                        visible: card.t === "list"; width: parent.width; spacing: 7
                        Repeater { model: card.t === "list" ? (card.d.items || []) : []
                            Row {
                                spacing: 10; opacity: 0
                                SequentialAnimation on opacity { PauseAnimation { duration: 140 + index * 140 } NumberAnimation { to: 1; duration: 280 } }
                                Rectangle { width: 6; height: 6; radius: 3; color: Theme.accent; y: 7 }
                                Text { text: modelData; width: 330; wrapMode: Text.Wrap; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14; lineHeight: 1.12 }
                            }
                        }
                    }

                    // ---- steps
                    Column {
                        visible: card.t === "steps"; width: parent.width; spacing: 10
                        Repeater { model: card.t === "steps" ? (card.d.items || []) : []
                            Row {
                                spacing: 12; opacity: 0
                                SequentialAnimation on opacity { PauseAnimation { duration: 140 + index * 170 } NumberAnimation { to: 1; duration: 300 } }
                                Rectangle { width: 26; height: 26; radius: 13; color: Theme.accent
                                    Text { anchors.centerIn: parent; text: index + 1; color: Theme.accentText; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold } }
                                Text { text: modelData; width: 306; wrapMode: Text.Wrap; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14; lineHeight: 1.12; anchors.verticalCenter: parent.verticalCenter }
                            }
                        }
                    }

                    // ---- flow: boxes joined by arrows
                    Column {
                        visible: card.t === "flow"; width: parent.width; spacing: 0
                        Repeater { model: card.t === "flow" ? (card.d.items || []) : []
                            Column {
                                width: parent.width; spacing: 0; opacity: 0
                                SequentialAnimation on opacity { PauseAnimation { duration: 140 + index * 200 } NumberAnimation { to: 1; duration: 300 } }
                                Item {
                                    visible: index > 0; width: parent.width; height: 20
                                    Rectangle { x: parent.width / 2 - 1; y: 2; width: 2; height: 12; color: Theme.accent }
                                    Canvas {
                                        x: parent.width / 2 - 6; y: 11; width: 12; height: 8
                                        onPaint: { const c = getContext("2d"); c.clearRect(0, 0, 12, 8); c.fillStyle = Theme.accent; c.beginPath(); c.moveTo(0, 0); c.lineTo(12, 0); c.lineTo(6, 8); c.closePath(); c.fill(); }
                                    }
                                }
                                Rectangle {
                                    width: parent.width; height: ft.implicitHeight + 18
                                    radius: (index === 0 || index === (card.d.items || []).length - 1) ? height / 2 : 10
                                    color: Qt.rgba(1, 1, 1, 0.06); border.width: 1.5; border.color: Theme.accent
                                    Text { id: ft; anchors.centerIn: parent; width: parent.width - 28; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                                        text: modelData; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14 }
                                }
                            }
                        }
                    }

                    // ---- table
                    Column {
                        id: tbl
                        visible: card.t === "table"; width: parent.width; spacing: 0
                        readonly property var cols: card.t === "table" ? (card.d.columns || []) : []
                        readonly property real cw: cols.length > 0 ? (width - 2) / cols.length : width
                        Row {
                            Repeater { model: tbl.cols
                                Text { width: tbl.cw; text: modelData; elide: Text.ElideRight; color: Theme.accent; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold; bottomPadding: 6 } }
                        }
                        Rectangle { width: parent.width; height: 1; color: Theme.faint }
                        Repeater { model: card.t === "table" ? (card.d.rows || []) : []
                            Row {
                                id: trow; property int ri: index; opacity: 0
                                SequentialAnimation on opacity { PauseAnimation { duration: 140 + index * 130 } NumberAnimation { to: 1; duration: 260 } }
                                Repeater { model: modelData
                                    Item {
                                        readonly property string v: String(modelData)
                                        readonly property bool yes: v.toLowerCase() === "yes" || v.toLowerCase() === "evet"
                                        readonly property bool no: v.toLowerCase() === "no" || v.toLowerCase() === "hayır"
                                        width: tbl.cw; height: cell.implicitHeight + 12
                                        Text { id: cell; width: parent.width - 6; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.Wrap
                                            text: parent.yes ? "✓" : parent.no ? "✗" : parent.v
                                            color: parent.yes ? win.okColor : parent.no ? Theme.danger : (index === 0 ? Theme.fg : Qt.rgba(1, 1, 1, 0.82))
                                            font.family: Theme.font; font.pixelSize: (parent.yes || parent.no) ? 16 : 13; font.weight: index === 0 ? Font.Medium : Font.Normal }
                                        Rectangle { anchors.bottom: parent.bottom; width: parent.width - 6; height: 1; color: Theme.card }
                                    }
                                }
                            }
                        }
                    }

                    // ---- timeline
                    Column {
                        visible: card.t === "timeline"; width: parent.width; spacing: 0
                        Repeater { model: card.t === "timeline" ? (card.d.events || []) : []
                            Item {
                                width: parent.width; height: Math.max(40, ev.implicitHeight + 14); opacity: 0
                                SequentialAnimation on opacity { PauseAnimation { duration: 140 + index * 190 } NumberAnimation { to: 1; duration: 300 } }
                                Rectangle { x: 5; y: index === 0 ? 8 : 0; width: 2; height: parent.height - (index === 0 ? 8 : 0) - (index === (card.d.events || []).length - 1 ? parent.height - 14 : 0); color: Theme.faint }
                                Rectangle { x: 0; y: 6; width: 12; height: 12; radius: 6; color: Theme.accent; border.width: 3; border.color: Qt.rgba(0.04, 0.04, 0.05, 1) }
                                Text { x: 24; y: 3; text: modelData.when; color: Theme.accent; font.family: Theme.mono; font.pixelSize: 12; font.weight: Font.Medium }
                                Text { id: ev; x: 24; y: 20; width: parent.width - 24; text: modelData.text; wrapMode: Text.Wrap; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14; lineHeight: 1.1 }
                            }
                        }
                    }

                    // ---- bars
                    Column {
                        visible: card.t === "bars"; width: parent.width; spacing: 9
                        Repeater { model: card.t === "bars" ? (card.d.labels || []) : []
                            Item {
                                readonly property real v: (card.d.values || [])[index] || 0
                                readonly property real mx: Math.max.apply(null, (card.d.values || [1]).concat([1e-9]))
                                width: parent.width; height: 24
                                Text { text: modelData; width: 92; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13 }
                                Rectangle {
                                    id: bar; x: 98; height: 14; radius: 7; anchors.verticalCenter: parent.verticalCenter; color: index % 2 ? win.warmColor : Theme.accent
                                    width: 4
                                    Component.onCompleted: width = Math.max(4, (parent.width - 98 - 70) * parent.v / parent.mx)
                                    Behavior on width { NumberAnimation { duration: 700 + index * 120; easing.type: Easing.OutCubic } }
                                }
                                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: parent.v + (card.d.unit ? " " + card.d.unit : ""); color: Theme.dim; font.family: Theme.mono; font.pixelSize: 11 }
                            }
                        }
                    }

                    // ---- graph (line chart that draws itself)
                    Item {
                        id: gwrap
                        visible: card.t === "graph" && (card.d.xs || []).length > 1
                        width: parent.width; height: 150
                        property real prog: 0
                        Component.onCompleted: prog = 1
                        Behavior on prog { NumberAnimation { duration: 1400; easing.type: Easing.InOutCubic } }
                        onProgChanged: gcv.requestPaint()
                        Canvas {
                            id: gcv
                            anchors.fill: parent
                            onPaint: {
                                const c = getContext("2d"); c.reset(); c.clearRect(0, 0, width, height);
                                const xs = card.d.xs || [], ys = card.d.ys || [], y2 = card.d.ys2 || [];
                                if (xs.length < 2) return;
                                const all = ys.concat(y2), mn = Math.min.apply(null, all), mx = Math.max.apply(null, all), pad = (mx - mn) * 0.12 || 1;
                                const lo = mn - pad, hi = mx + pad, x0 = Math.min.apply(null, xs), x1 = Math.max.apply(null, xs);
                                const L = 34, R = 6, T = 8, B = 20, W = width - L - R, H = height - T - B;
                                const px = v => L + (v - x0) / ((x1 - x0) || 1) * W, py = v => T + H - (v - lo) / (hi - lo) * H;
                                c.strokeStyle = "rgba(255,255,255,0.10)"; c.lineWidth = 1; c.fillStyle = "rgba(255,255,255,0.5)"; c.font = "10px monospace";
                                for (let i = 0; i <= 3; i++) {
                                    const yy = T + H * i / 3; c.beginPath(); c.moveTo(L, yy); c.lineTo(L + W, yy); c.stroke();
                                    const val = hi - (hi - lo) * i / 3; c.textAlign = "right"; c.fillText(Math.abs(val) >= 100 ? Math.round(val) : val.toFixed(1), L - 4, yy + 3);
                                }
                                c.textAlign = "center"; c.fillText(String(x0), L, height - 5); c.fillText(String(x1), L + W, height - 5);
                                const line = (arr, col) => {
                                    const n = arr.length, lim = (n - 1) * gwrap.prog;
                                    c.strokeStyle = col; c.lineWidth = 2.5; c.lineJoin = "round"; c.lineCap = "round"; c.beginPath();
                                    for (let i = 0; i < n; i++) {
                                        let x = px(xs[i]), y = py(arr[i]);
                                        if (i > lim) { const f = lim - (i - 1); if (f <= 0) break; x = px(xs[i - 1]) + (x - px(xs[i - 1])) * f; y = py(arr[i - 1]) + (y - py(arr[i - 1])) * f; }
                                        if (i === 0) c.moveTo(x, y); else c.lineTo(x, y);
                                        if (i > lim) break;
                                    }
                                    c.stroke(); c.fillStyle = col;
                                    for (let i = 0; i < n; i++) if (i <= lim && n <= 12) { c.beginPath(); c.arc(px(xs[i]), py(arr[i]), 3, 0, Math.PI * 2); c.fill(); }
                                };
                                line(ys, "" + Theme.accent);
                                if (y2.length === ys.length) line(y2, "" + win.warmColor);
                            }
                            Connections { target: Theme; function onAccentChanged() { gcv.requestPaint(); } }
                        }
                    }
                    Text { visible: card.t === "graph" && (card.d.label || "") !== ""; text: card.d.label || ""; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }

                    // ---- stat
                    Row {
                        visible: card.t === "stat"; spacing: 8
                        Text { id: sv; text: card.d.value || ""; color: Theme.accent; font.family: Theme.font; font.pixelSize: 52; font.weight: Font.Bold }
                        Text { text: card.d.unit || ""; color: Theme.dim; font.family: Theme.font; font.pixelSize: 20; anchors.baseline: sv.baseline }
                    }
                    Text { visible: card.t === "stat"; width: parent.width; text: card.d.label || ""; wrapMode: Text.Wrap; color: Theme.dim; font.family: Theme.font; font.pixelSize: 13 }
                }
            }
        }
    }
}
