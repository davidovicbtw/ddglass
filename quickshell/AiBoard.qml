import QtQuick
import Quickshell
import Quickshell.Wayland
import "singletons"

// The assistant's drawing board (tool explain_visually). Cards are scattered around the screen, fly out of the notch, can be
// dragged, and are joined by arrows that draw themselves. Besides the plain card types there are animated ones: golden (spiral),
// digits (a number that never ends), graph with a limit line, draw (own sketch) and photo with rings / underlined words.
// Data: ~/.local/state/ddai/widgets.json (kind "explain"; ref / to / from describe the arrows). Only the cards take clicks.
PanelWindow {
    id: win
    visible: AiData.explainCards.length > 0
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region { regions: maskRegions.instances }
    WlrLayershell.namespace: "ddglass-aiexplain"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property color okColor: "#6ee7a8"
    readonly property color warmColor: "#ffb86b"

    Item {
        id: board
        anchors.fill: parent
        property var byId: ({})          // card id -> data (mutated in place)
        property var slotOf: ({})        // card id -> slot name
        property var links: []           // {a, b, label, born}
        property int geoVer: 0
        readonly property var order: ["tr", "l", "br", "tl", "b", "bl", "t", "c", "r"]
        readonly property var slotPos: ({ tl: [0.17, 0.27], t: [0.5, 0.2], tr: [0.83, 0.26], l: [0.14, 0.52], c: [0.5, 0.52], r: [0.86, 0.52],
                                           bl: [0.19, 0.77], b: [0.5, 0.8], br: [0.81, 0.77] })

        ListModel { id: cardsModel }

        function hlHtml(t, ws) {
            let s = String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
            for (const w of ws) {
                if (!w) continue;
                const e = String(w).replace(/&/g, "&amp;").replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
                s = s.replace(new RegExp(e, "gi"), m => "<b><u><font color=\"" + Theme.accent + "\">" + m + "</font></u></b>");
            }
            return s;
        }
        function itemFor(i) { return cardRep.itemAt(i); }
        // push a card out of any card it overlaps (least movement), keep it on screen
        function separate(card) {
            for (let pass = 0; pass < 4; pass++) {
                let moved = false;
                for (let k = 0; k < cardRep.count; k++) {
                    const o = cardRep.itemAt(k);
                    if (!o || o === card || o.dead) continue;
                    const gap = 24;
                    const ox = Math.min(card.x + card.width, o.x + o.width) - Math.max(card.x, o.x) + gap;
                    const oy = Math.min(card.y + card.height, o.y + o.height) - Math.max(card.y, o.y) + gap;
                    if (ox <= gap || oy <= gap) continue;
                    if (ox < oy) card.x += (card.x + card.width / 2 < o.x + o.width / 2 ? -ox : ox);
                    else card.y += (card.y + card.height / 2 < o.y + o.height / 2 ? -oy : oy);
                    card.x = Math.max(8, Math.min(board.width - card.width - 8, card.x));
                    card.y = Math.max(40, Math.min(board.height - card.height - 8, card.y));
                    moved = true;
                }
                if (!moved) break;
            }
        }
        function bump() { geoVer++; arrows.requestPaint(); }

        function takeSlot(w) {
            const used = {};
            for (const k in slotOf) if (byId[k]) used[slotOf[k]] = true;
            let s = w.at && !used[w.at] ? w.at : "";
            if (!s) { const free = order.filter(o => !used[o]); if (free.length) s = free[Math.floor(Math.random() * free.length)]; }
            if (!s) s = order[Object.keys(slotOf).length % order.length];
            slotOf[w.id] = s;
        }
        function rebuildLinks() {
            const ref2id = {};
            for (const k in byId) if (byId[k].ref) ref2id[byId[k].ref] = k;
            const old = {};
            for (const l of links) old[l.a + ">" + l.b] = l;
            const out = [], seen = {};
            const add = (a, b, label, born) => {
                if (!a || !b || a === b || seen[a + ">" + b]) return;
                seen[a + ">" + b] = true;
                out.push(old[a + ">" + b] || { a: a, b: b, label: label || "", born: born });
            };
            for (let i = 0; i < cardsModel.count; i++) {
                const m = cardsModel.get(i); if (m.dead) continue;
                const d = byId[m.cid]; if (!d) continue;
                const born = Date.now() + 60;
                for (const t of (d.to || [])) add(m.cid, ref2id[t.id], t.label, born);
                if (d.from) add(ref2id[d.from.id], m.cid, d.from.label, born);
            }
            links = out;
            linkTimer.restart();
            arrows.requestPaint();
        }
        function sync() {
            const list = AiData.explainCards, ids = list.map(w => w.id);
            let changed = false;
            for (let i = 0; i < cardsModel.count; i++) {
                const m = cardsModel.get(i);
                if (!m.dead && ids.indexOf(m.cid) < 0) { cardsModel.setProperty(i, "dead", true); killTimer.restart(); changed = true; }
            }
            for (const w of list) {
                if (!byId[w.id]) { byId[w.id] = w; takeSlot(w); cardsModel.append({ cid: w.id, dead: false }); changed = true; }
            }
            if (changed) rebuildLinks();
        }
        Component.onCompleted: sync()
        Connections { target: AiData; function onExplainCardsChanged() { board.sync(); } }
        Timer {
            id: killTimer; interval: 420
            onTriggered: {
                for (let i = cardsModel.count - 1; i >= 0; i--) {
                    const m = cardsModel.get(i);
                    if (m.dead) { delete board.byId[m.cid]; delete board.slotOf[m.cid]; cardsModel.remove(i); }
                }
                board.rebuildLinks();
            }
        }
        // arrows keep drawing for a moment after they are born
        Timer { id: linkTimer; interval: 16; repeat: true; running: false
            onTriggered: { arrows.requestPaint(); if (board.links.every(l => Date.now() - l.born > 800)) stop(); } }

        // ---- arrows
        Canvas {
            id: arrows
            anchors.fill: parent
            z: 0
            function edge(it, tx, ty) {
                const cx = it.x + it.width / 2, cy = it.y + it.height / 2, dx = tx - cx, dy = ty - cy;
                const hw = it.width / 2 + 7, hh = it.height / 2 + 7;
                const k = Math.min(hw / Math.max(1e-6, Math.abs(dx)), hh / Math.max(1e-6, Math.abs(dy)));
                return [cx + dx * k, cy + dy * k];
            }
            onPaint: {
                const c = getContext("2d"); c.reset(); c.clearRect(0, 0, width, height);
                const items = {};
                for (let i = 0; i < cardRep.count; i++) { const it = cardRep.itemAt(i); if (it) items[it.cid] = it; }
                const acc = "" + Theme.accent;
                for (const L of board.links) {
                    const A = items[L.a], B = items[L.b];
                    if (!A || !B || !A.shown) continue;
                    let p = Math.max(0, Math.min(1, (Date.now() - L.born) / 700));
                    if (p <= 0) continue;
                    p = 1 - Math.pow(1 - p, 3);
                    const ac = [A.x + A.width / 2, A.y + A.height / 2], bc = [B.x + B.width / 2, B.y + B.height / 2];
                    const P0 = edge(A, bc[0], bc[1]), P3 = edge(B, ac[0], ac[1]);
                    const mx = (P0[0] + P3[0]) / 2, my = (P0[1] + P3[1]) / 2, dx = P3[0] - P0[0], dy = P3[1] - P0[1], dist = Math.hypot(dx, dy) || 1;
                    const C = [mx - dy / dist * dist * 0.16, my + dx / dist * dist * 0.16];
                    const pt = t => [(1 - t) * (1 - t) * P0[0] + 2 * (1 - t) * t * C[0] + t * t * P3[0], (1 - t) * (1 - t) * P0[1] + 2 * (1 - t) * t * C[1] + t * t * P3[1]];
                    c.strokeStyle = acc; c.fillStyle = acc; c.lineWidth = 2.6; c.lineCap = "round"; c.lineJoin = "round";
                    c.globalAlpha = 0.9;
                    c.beginPath(); c.moveTo(P0[0], P0[1]);
                    const steps = 36;
                    for (let i = 1; i <= steps; i++) { const q = pt(p * i / steps); c.lineTo(q[0], q[1]); }
                    c.stroke();
                    const e = pt(p), e0 = pt(Math.max(0, p - 0.03)), ang = Math.atan2(e[1] - e0[1], e[0] - e0[0]);
                    c.beginPath(); c.moveTo(e[0], e[1]);
                    c.lineTo(e[0] - 13 * Math.cos(ang - 0.42), e[1] - 13 * Math.sin(ang - 0.42));
                    c.lineTo(e[0] - 13 * Math.cos(ang + 0.42), e[1] - 13 * Math.sin(ang + 0.42));
                    c.closePath(); c.fill();
                    if (L.label && p > 0.7) {
                        const m = pt(0.5);
                        c.font = "12px sans-serif"; const tw = c.measureText(L.label).width + 18;
                        c.globalAlpha = Math.min(1, (p - 0.7) / 0.3);
                        c.fillStyle = "rgba(10,10,13,0.94)"; c.beginPath(); c.moveTo(m[0] - tw / 2 + 11, m[1] - 11); c.lineTo(m[0] + tw / 2 - 11, m[1] - 11);
                        c.arc(m[0] + tw / 2 - 11, m[1], 11, -Math.PI / 2, Math.PI / 2); c.lineTo(m[0] - tw / 2 + 11, m[1] + 11); c.arc(m[0] - tw / 2 + 11, m[1], 11, Math.PI / 2, 1.5 * Math.PI); c.fill();
                        c.strokeStyle = acc; c.lineWidth = 1.2; c.stroke();
                        c.fillStyle = "rgba(255,255,255,0.92)"; c.textAlign = "center"; c.textBaseline = "middle"; c.fillText(L.label, m[0], m[1] + 0.5);
                    }
                }
            }
            Connections { target: Theme; function onAccentChanged() { arrows.requestPaint(); } }
        }

        // ---- the cards
        Repeater {
            id: cardRep
            model: cardsModel
            Rectangle {
                id: card
                required property string cid
                required property bool dead
                required property int index
                readonly property var d: board.byId[cid]
                readonly property string t: d.ctype || "card"
                property bool shown: false
                property bool hlOn: false
                z: 1
                width: 380
                height: body.implicitHeight + 32
                radius: 22
                color: Qt.rgba(0.04, 0.04, 0.05, 0.95)
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.11)
                opacity: (shown && !dead) ? 1 : 0
                scale: (shown && !dead) ? 1 : (dead ? 0.94 : 0.6)
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 520; easing.type: Easing.OutBack } }
                Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                onXChanged: board.bump()
                onYChanged: board.bump()
                onHeightChanged: { board.bump(); if (shown) sepTimer.restart(); }
                Timer { id: sepTimer; interval: 350; onTriggered: board.separate(card) }
                onShownChanged: board.bump()
                Component.onCompleted: { x = board.width / 2 - width / 2; y = 80; flyTimer.start(); }

                Timer { id: flyTimer; interval: 40
                    onTriggered: {
                        // random spot that does not cover another card, fairly close to the card the arrow comes from
                        const others = [];
                        for (let k = 0; k < cardRep.count; k++) { const it = cardRep.itemAt(k); if (it && it !== card && !it.dead) others.push(it); }
                        const lk = board.links.find(l => l.b === card.cid), src = lk ? others.find(o => o.cid === lk.a) : null;
                        let tx = 12, ty = 54, best = 1e18;
                        for (let n = 0; n < 80; n++) {
                            const cx = 12 + Math.random() * Math.max(1, board.width - card.width - 24), cy = 54 + Math.random() * Math.max(1, board.height - card.height - 66);
                            let ov = 0;
                            for (const o of others) {
                                const w = Math.min(cx + card.width + 24, o.x + o.width) - Math.max(cx - 24, o.x), h = Math.min(cy + card.height + 24, o.y + o.height) - Math.max(cy - 24, o.y);
                                if (w > 0 && h > 0) ov += w * h;
                            }
                            const sc = ov * 10 + (src ? Math.hypot(cx - src.x, cy - src.y) * 0.8 : 0) + Math.random() * 500;
                            if (sc < best) { best = sc; tx = cx; ty = cy; }
                        }
                        card.x = tx; card.y = ty; board.separate(card); hlTimer.start();
                        // arrow first, the box pops up where it ends
                        if (board.links.some(l => l.b === card.cid)) showTimer.start(); else card.shown = true;
                    } }
                Timer { id: showTimer; interval: 720; onTriggered: card.shown = true }
                Timer { id: hlTimer; interval: 2300; onTriggered: card.hlOn = true }
                ParallelAnimation { id: flyAnim
                    NumberAnimation { id: flyX; target: card; property: "x"; duration: 760; easing.type: Easing.OutCubic }
                    NumberAnimation { id: flyY; target: card; property: "y"; duration: 760; easing.type: Easing.OutCubic } }

                // drag the card by its background
                MouseArea {
                    anchors.fill: parent; z: -1
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    drag.target: card; drag.minimumX: 0; drag.maximumX: board.width - card.width; drag.minimumY: 40; drag.maximumY: board.height - card.height
                    onPressed: flyAnim.stop()
                    onReleased: board.separate(card)
                }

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
                        id: capText
                        visible: (card.t === "card" || card.t === "photo") && text !== ""
                        width: parent.width; wrapMode: Text.Wrap
                        text: (card.hlOn && (card.d.hl || []).length > 0) ? board.hlHtml(card.d.text || "", card.d.hl) : (card.d.text || "")
                        textFormat: (card.hlOn && (card.d.hl || []).length > 0) ? Text.StyledText : Text.MarkdownText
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
                        Repeater {
                            model: card.t === "photo" ? (card.d.marks || []) : []
                            Item {
                                id: mk
                                required property var modelData
                                required property int index
                                readonly property var fx: ({ c: 0.5, t: 0.5, b: 0.5, l: 0.2, r: 0.8, tl: 0.2, tr: 0.8, bl: 0.2, br: 0.8 })
                                readonly property var fy: ({ c: 0.5, t: 0.22, b: 0.78, l: 0.5, r: 0.5, tl: 0.22, tr: 0.22, bl: 0.78, br: 0.78 })
                                x: parent.width * fx[modelData.at] ; y: parent.height * fy[modelData.at]
                                opacity: 0; scale: 0.3
                                SequentialAnimation on opacity { running: card.shown; PauseAnimation { duration: 1000 + mk.index * 450 } NumberAnimation { to: 1; duration: 260 } }
                                SequentialAnimation on scale { running: card.shown; PauseAnimation { duration: 1000 + mk.index * 450 } NumberAnimation { to: 1; duration: 420; easing.type: Easing.OutBack } }
                                Rectangle {
                                    id: ringR
                                    width: 58; height: 58; radius: 29; x: -29; y: -29; color: Qt.rgba(1, 1, 1, 0.05); border.width: 3; border.color: Theme.accent
                                    SequentialAnimation on scale { running: mk.opacity > 0.9; loops: Animation.Infinite
                                        NumberAnimation { from: 0.88; to: 1.1; duration: 700; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: 0.88; duration: 700; easing.type: Easing.InOutSine } }
                                }
                                Rectangle {
                                    visible: mk.modelData.label !== ""
                                    x: Math.max(-mk.x + 6, Math.min(parent.parent.width - mk.x - width - 6, -width / 2)); y: 33
                                    height: 22; width: ml.implicitWidth + 18; radius: 11; color: Qt.rgba(0, 0, 0, 0.82); border.width: 1; border.color: Theme.accent
                                    Text { id: ml; anchors.centerIn: parent; text: mk.modelData.label; color: Theme.fg; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Medium }
                                }
                            }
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
                        Behavior on prog { NumberAnimation { duration: card.d.limit !== undefined ? 3000 : 1400; easing.type: Easing.InOutCubic } }
                        onProgChanged: gcv.requestPaint()
                        Canvas {
                            id: gcv
                            anchors.fill: parent
                            onPaint: {
                                const c = getContext("2d"); c.reset(); c.clearRect(0, 0, width, height);
                                const xs = card.d.xs || [], ys = card.d.ys || [], y2 = card.d.ys2 || [];
                                if (xs.length < 2) return;
                                const lim0 = card.d.limit, all = ys.concat(y2).concat(lim0 !== undefined ? [lim0] : []), mn = Math.min.apply(null, all), mx = Math.max.apply(null, all), pad = (mx - mn) * 0.12 || 1;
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
                                if (lim0 !== undefined) {
                                    const ly = py(lim0); c.strokeStyle = "" + win.warmColor; c.lineWidth = 1.5;
                                    for (let dx = L; dx < L + W; dx += 9) { c.beginPath(); c.moveTo(dx, ly); c.lineTo(Math.min(dx + 5, L + W), ly); c.stroke(); }
                                    c.fillStyle = "" + win.warmColor; c.textAlign = "right"; c.font = "11px monospace"; c.fillText("→ " + lim0, L + W, ly - 5);
                                }
                                line(ys, "" + Theme.accent);
                                if (y2.length === ys.length) line(y2, "" + win.warmColor);
                            }
                            Connections { target: Theme; function onAccentChanged() { gcv.requestPaint(); } }
                        }
                    }
                    Text { visible: card.t === "graph" && (card.d.label || "") !== ""; text: card.d.label || ""; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }


                    // ---- golden: Fibonacci squares + a spiral that draws itself
                    Item {
                        id: gold
                        visible: card.t === "golden"; width: parent.width; height: card.t === "golden" ? width / 1.618 + 26 : 0
                        property real prog: 0
                        NumberAnimation on prog { running: card.t === "golden" && card.shown; from: 0; to: (card.d.squares || 8) + 0.7; duration: (card.d.squares || 8) * 560; easing.type: Easing.InOutSine }
                        onProgChanged: goldCv.requestPaint()
                        Canvas {
                            id: goldCv
                            width: parent.width; height: parent.width / 1.618
                            onPaint: {
                                const c = getContext("2d"); c.reset(); c.clearRect(0, 0, width, height);
                                const n = card.d.squares || 8, H = height - 2, W = H * 1.618034, ox = (width - W) / 2;
                                let x = ox + 1, y = 1, w = W, h = H;
                                const fib = [1, 1]; for (let i = 2; i < n; i++) fib.push(fib[i - 1] + fib[i - 2]);
                                const PI = Math.PI;
                                for (let k = 0; k < n; k++) {
                                    const dir = k % 4, f = Math.max(0, Math.min(1, gold.prog - k));
                                    let s, rx, ry, cx, cy, a0;
                                    if (dir === 0) { s = h; rx = x; ry = y; cx = x + s; cy = y + s; a0 = PI; }
                                    else if (dir === 1) { s = w; rx = x; ry = y; cx = x; cy = y + s; a0 = 1.5 * PI; }
                                    else if (dir === 2) { s = h; rx = x + w - s; ry = y; cx = rx; cy = y; a0 = 0; }
                                    else { s = w; rx = x; ry = y + h - s; cx = x + s; cy = ry; a0 = 0.5 * PI; }
                                    if (f > 0) {
                                        c.fillStyle = Qt.rgba(1, 1, 1, 0.03 + 0.05 * (k % 2)); c.fillRect(rx, ry, s, s);
                                        c.strokeStyle = "rgba(255,255,255,0.22)"; c.lineWidth = 1; c.strokeRect(rx, ry, s, s);
                                        c.fillStyle = "rgba(255,255,255," + (0.55 * f) + ")"; c.textAlign = "center"; c.textBaseline = "middle";
                                        c.font = Math.round(Math.max(8, Math.min(22, s * 0.34))) + "px sans-serif"; c.fillText(String(fib[n - 1 - k]), rx + s / 2, ry + s / 2);
                                        c.strokeStyle = "" + win.warmColor; c.lineWidth = 3; c.lineCap = "round";
                                        c.beginPath(); c.arc(cx, cy, s, a0, a0 + PI / 2 * f, false); c.stroke();
                                    }
                                    if (dir === 0) { x += s; w -= s; } else if (dir === 1) { y += s; h -= s; } else if (dir === 2) { w -= s; } else { h -= s; }
                                }
                            }
                            Connections { target: Theme; function onAccentChanged() { goldCv.requestPaint(); } }
                        }
                        Text { y: parent.width / 1.618 + 6; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: card.d.caption || ""
                            color: win.warmColor; font.family: Theme.mono; font.pixelSize: 13; font.weight: Font.Medium }
                    }

                    // ---- digits: the digits of a constant keep appearing, there is no end
                    Item {
                        id: dig
                        visible: card.t === "digits"; width: parent.width; height: card.t === "digits" ? 86 : 0
                        readonly property string full: card.d.digits || ""
                        property int count: 0
                        NumberAnimation on count { running: card.t === "digits" && card.shown; from: 0; to: dig.full.length; duration: Math.max(1, dig.full.length) * 120 }
                        Item {
                            id: digClip
                            width: parent.width; height: 50; clip: true
                            Text {
                                id: digText
                                y: 2
                                text: dig.full.slice(0, dig.count) + (dig.count < dig.full.length ? "▍" : " …")
                                x: Math.min(0, digClip.width - 16 - implicitWidth)
                                color: Theme.accent; font.family: Theme.mono; font.pixelSize: 34; font.weight: Font.Medium
                            }
                            Rectangle { width: 46; height: parent.height
                                gradient: Gradient { orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: Qt.rgba(0.04, 0.04, 0.05, 1) }
                                    GradientStop { position: 1; color: Qt.rgba(0.04, 0.04, 0.05, 0) } } }
                        }
                        Text {
                            y: 58; width: parent.width
                            text: (card.d.caption || "") !== "" ? card.d.caption : (Math.max(0, dig.count - 1) + " basamak yazıldı, sonu yok  ∞")
                            color: Theme.dim; font.family: Theme.mono; font.pixelSize: 12
                        }
                    }

                    // ---- draw: the assistant's own sketch, shapes drawn one after the other (100 x 60 space)
                    Item {
                        id: drw
                        visible: card.t === "draw"; width: parent.width; height: card.t === "draw" ? width * 0.6 + ((card.d.caption || "") !== "" ? 22 : 0) : 0
                        property real prog: 0
                        readonly property int nItems: card.t === "draw" ? (card.d.items || []).length : 0
                        NumberAnimation on prog { running: card.t === "draw" && card.shown && drw.nItems > 0; from: 0; to: drw.nItems + 0.2; duration: Math.max(1600, drw.nItems * 520); easing.type: Easing.Linear }
                        onProgChanged: drwCv.requestPaint()
                        Canvas {
                            id: drwCv
                            width: parent.width; height: parent.width * 0.6
                            onPaint: {
                                const c = getContext("2d"); c.reset(); c.clearRect(0, 0, width, height);
                                const k = width / 100, items = card.d.items || [];
                                const col = n => n === "warm" ? "" + win.warmColor : n === "fg" ? "rgba(255,255,255,0.9)" : n === "ok" ? "" + win.okColor : "" + Theme.accent;
                                c.lineWidth = 2.4; c.lineCap = "round"; c.lineJoin = "round"; c.textBaseline = "middle";
                                for (let i = 0; i < items.length; i++) {
                                    const it = items[i], f = Math.max(0, Math.min(1, drw.prog - i));
                                    if (f <= 0) break;
                                    const cl = col(it.color); c.strokeStyle = cl; c.fillStyle = cl; c.globalAlpha = 1;
                                    if (it.k === "line" || it.k === "arrow") {
                                        const x1 = it.x * k, y1 = it.y * k, x2 = x1 + (it.x2 * k - x1) * f, y2 = y1 + (it.y2 * k - y1) * f;
                                        c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.stroke();
                                        if (it.k === "arrow" && f > 0.15) {
                                            const a = Math.atan2(y2 - y1, x2 - x1);
                                            c.beginPath(); c.moveTo(x2, y2); c.lineTo(x2 - 11 * Math.cos(a - 0.45), y2 - 11 * Math.sin(a - 0.45)); c.lineTo(x2 - 11 * Math.cos(a + 0.45), y2 - 11 * Math.sin(a + 0.45)); c.closePath(); c.fill();
                                        }
                                    } else if (it.k === "rect") {
                                        c.strokeRect(it.x * k, it.y * k, it.w * k * f, it.h * k * f);
                                    } else if (it.k === "circle") {
                                        c.beginPath(); c.arc(it.x * k, it.y * k, Math.max(1, it.r * k), -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * f, false); c.stroke();
                                    } else if (it.k === "dot") {
                                        c.beginPath(); c.arc(it.x * k, it.y * k, 4.5 * f, 0, Math.PI * 2); c.fill();
                                    } else if (it.k === "text") {
                                        c.globalAlpha = f; c.font = "14px sans-serif"; c.textAlign = "center"; c.fillText(it.text, it.x * k, it.y * k);
                                    }
                                }
                            }
                            Connections { target: Theme; function onAccentChanged() { drwCv.requestPaint(); } }
                        }
                        Text { y: parent.width * 0.6 + 4; width: parent.width; visible: (card.d.caption || "") !== ""; text: card.d.caption || ""; wrapMode: Text.Wrap
                            color: Theme.dim; font.family: Theme.font; font.pixelSize: 12 }
                    }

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

    Variants {
        id: maskRegions
        model: { const a = []; for (let i = 0; i < cardRep.count; i++) a.push(i); return a; }
        Region {
            required property var modelData
            item: { board.geoVer; return board.itemFor(modelData); }
        }
    }
}
