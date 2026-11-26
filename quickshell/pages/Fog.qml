import QtQuick
import "../singletons"

// Condensation over the results. Typing, arrow keys and the pointer wipe it; it creeps back when you stop.
Item {
    id: root
    clip: true
    property var ops: []
    property var sweeps: []
    property real fade: 0
    NumberAnimation on fade { from: 0; to: 1; duration: 600; easing.type: Easing.OutCubic }
    opacity: fade

    property bool armed: false
    Timer { running: true; interval: 800; onTriggered: root.armed = true }
    function sweep(x, y) {
        if (!armed) return;
        sweeps.push({ x: x, y: y, r: 0, max: Math.hypot(Math.max(x, width - x), Math.max(y, 260 - y)) + 20 });
        idle.restart();
        tick.start();
    }
    function wipe(x, y) { if (!armed) return; ops.push({ x: x, y: y }); idle.restart(); cv.requestPaint(); }

    Timer { id: tick; interval: 16; repeat: true
        onTriggered: {
            for (const s of root.sweeps) s.r += 10 + s.r * 0.12;
            root.sweeps = root.sweeps.filter(s => s.r < s.max);
            if (root.sweeps.length === 0) stop();
            cv.requestPaint();
        } }
    // after a few quiet seconds the glass fogs up again
    Timer { id: idle; interval: 4500; onTriggered: regrow.start() }
    Timer { id: regrow; interval: 300; repeat: true; property int n: 0
        onTriggered: { cv.regrowing = true; cv.requestPaint(); if (++n > 14) { n = 0; stop(); } } }

    HoverHandler {
        id: hh
        onPointChanged: if (hovered) { const p = point.position; root.wipe(p.x, p.y); }
    }

    Canvas {
        id: cv
        width: root.width; height: 260
        property bool regrowing: false
        property bool fresh: true
        property var drops: []
        onAvailableChanged: if (available) requestPaint()
        Component.onCompleted: { console.log("fog canvas", width, height, available); requestPaint(); }
        function veil(c, a) {
            c.globalCompositeOperation = "source-over";
            c.fillStyle = "rgba(58,68,84," + a + ")";
            c.fillRect(0, 0, width, height);
        }
        onPaint: {
            const c = getContext("2d"); console.log("fog paint", fresh);
            if (fresh) {
                fresh = false;
                c.clearRect(0, 0, width, height);
                veil(c, 0.97);
                // condensation droplets
                for (let i = 0; i < 520; i++) {
                    const x = Math.random() * width, y = Math.random() * height, r = 0.6 + Math.random() * 2.2;
                    c.beginPath(); c.arc(x, y, r, 0, 6.2832);
                    c.fillStyle = "rgba(200,215,235," + (0.05 + Math.random() * 0.16) + ")";
                    c.fill();
                }
                return;
            }
            if (regrowing) { regrowing = false; veil(c, 0.07); }
            c.globalCompositeOperation = "destination-out";
            for (const s of root.sweeps) {
                const g = c.createRadialGradient(s.x, s.y, Math.max(0, s.r * 0.55), s.x, s.y, s.r + 1);
                g.addColorStop(0, "rgba(0,0,0,1)");
                g.addColorStop(1, "rgba(0,0,0,0)");
                c.fillStyle = g;
                c.beginPath(); c.arc(s.x, s.y, s.r + 1, 0, 6.2832); c.fill();
            }
            for (const o of root.ops) {
                const g = c.createRadialGradient(o.x, o.y, 4, o.x, o.y, 30);
                g.addColorStop(0, "rgba(0,0,0,1)");
                g.addColorStop(1, "rgba(0,0,0,0)");
                c.fillStyle = g;
                c.beginPath(); c.arc(o.x, o.y, 30, 0, 6.2832); c.fill();
            }
            root.ops = [];
        }
    }
}
