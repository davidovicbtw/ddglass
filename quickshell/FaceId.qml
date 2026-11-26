import QtQuick

// Face ID glyph, ported from sheepymeh/faceid-css (MIT) to a Canvas. `t` is seconds into the sequence:
// 0-0.3 corners + face, 0.3-0.8 corners flare out and fade, 0.3-1.3 the rings tumble blue -> white,
// 1.0-1.5 the tick draws. Hold t at 0 for the idle "scanning" face, run t 0 -> 1.6 for success.
Canvas {
    id: c
    property real t: 0
    property real sc: 1
    property bool showFace: true
    property color tint: "#ffffff"
    width: 80 * sc; height: 80 * sc
    onTChanged: requestPaint()
    onTintChanged: requestPaint()
    onScChanged: requestPaint()

    function clamp(x) { return Math.max(0, Math.min(1, x)); }
    function lerp(a, b, k) { return a + (b - a) * k; }
    // piecewise linear through [pos, value] stops
    function keys(stops, u) {
        for (let i = 1; i < stops.length; i++)
            if (u <= stops[i][0]) return lerp(stops[i - 1][1], stops[i][1], (u - stops[i - 1][0]) / (stops[i][0] - stops[i - 1][0]));
        return stops[stops.length - 1][1];
    }
    function ringColor(u) {   // transparent -> #1260cc -> #29c5f6 -> #1260cc -> white
        const s = [[0, 0, 0, 0, 0], [0.2, 18, 96, 204, 1], [0.5, 41, 197, 246, 1], [0.8, 18, 96, 204, 1], [1, 255, 255, 255, 1]];
        for (let i = 1; i < s.length; i++) if (u <= s[i][0]) {
            const k = (u - s[i - 1][0]) / (s[i][0] - s[i - 1][0]);
            return [lerp(s[i - 1][1], s[i][1], k), lerp(s[i - 1][2], s[i][2], k), lerp(s[i - 1][3], s[i][3], k), lerp(s[i - 1][4], s[i][4], k)];
        }
        return [255, 255, 255, 1];
    }
    // a circle of radius r tipped about an in-plane axis: an ellipse whose minor radius is r*|cos(theta)|
    function ring(ctx, axisDeg, thetaDeg, r) {
        const minor = Math.max(0.6, Math.abs(Math.cos(thetaDeg * Math.PI / 180)) * r);
        ctx.save();
        ctx.translate(40, 40);
        ctx.rotate(axisDeg * Math.PI / 180);
        ctx.beginPath();
        ctx.ellipse(-r, -minor, 2 * r, 2 * minor);
        ctx.stroke();
        ctx.restore();
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        ctx.scale(sc, sc);
        ctx.lineCap = "round"; ctx.lineJoin = "round";
        const t = c.t, tc = Qt.color(c.tint);
        const rgb = (a) => "rgba(" + Math.round(tc.r * 255) + "," + Math.round(tc.g * 255) + "," + Math.round(tc.b * 255) + "," + a + ")";

        // corner brackets: extend and fade
        const e = clamp((t - 0.3) / 0.5), ee = e * e;
        if (showFace && ee < 1) {
            ctx.strokeStyle = rgb(1 - ee); ctx.lineWidth = lerp(4, 6, ee);
            const m = [[1, 0, 0, 1, 0, 0], [0, 1, -1, 0, 80, 0], [0, -1, 1, 0, 0, 80], [-1, 0, 0, -1, 80, 80]];
            for (const k of m) {
                ctx.save(); ctx.transform(k[0], k[1], k[2], k[3], k[4], k[5]);
                ctx.beginPath();
                ctx.moveTo(lerp(2, 8, ee), lerp(22.5, 30, ee)); ctx.lineTo(lerp(2, 8, ee), lerp(14, 30, ee));
                ctx.quadraticCurveTo(lerp(2, 8, ee), lerp(2, 8, ee), lerp(14, 30, ee), lerp(2, 8, ee));
                ctx.lineTo(lerp(22.5, 38, ee), lerp(2, 8, ee));
                ctx.stroke(); ctx.restore();
            }
        }

        // face
        const fa = 1 - clamp((t - 0.3) / 0.2);
        if (showFace && fa > 0) {
            ctx.strokeStyle = rgb(fa); ctx.lineWidth = 4;
            ctx.beginPath(); ctx.moveTo(23.5, 30); ctx.lineTo(23.5, 36); ctx.moveTo(56.5, 30); ctx.lineTo(56.5, 36); ctx.stroke();
            ctx.beginPath(); ctx.moveTo(42, 30); ctx.lineTo(42, 45); ctx.quadraticCurveTo(42, 48.5, 38.5, 48.5); ctx.lineTo(37, 48.5); ctx.stroke();
            ctx.beginPath(); ctx.arc(40, 43.5, 19, 16 / 19, 44 / 19); ctx.stroke();
        }

        // tumbling rings: [delay, radius, alpha-scale, set]
        if (t > 0.3) {
            const defs = [[0, 33, 1, 1], [0.075, 30.5, 0.7, 1], [0.15, 30.5, 0.7, 1], [0, 33, 1, 2], [0.075, 30.5, 0.7, 2], [0.15, 30.5, 0.7, 2]];
            ctx.lineWidth = 4;
            for (const d of defs) {
                const u = clamp((t - 0.3 - d[0]) / 1.0);
                if (u <= 0) continue;
                const col = ringColor(u);
                let a = col[3] * d[2];
                if (d[2] < 1) a *= 1 - clamp((u - 0.7) / 0.1);   // trailing copies fade out
                if (a <= 0.01) continue;
                ctx.strokeStyle = "rgba(" + Math.round(col[0]) + "," + Math.round(col[1]) + "," + Math.round(col[2]) + "," + a + ")";
                let axis, theta;
                if (d[3] === 1) {
                    axis = keys([[0, 0], [0.25, -35], [0.4, 76], [0.6, 123], [1, 0]], u);
                    theta = keys([[0, 0], [0.25, -160], [0.4, 100], [0.6, 100], [1, 0]], u);
                } else {
                    axis = keys([[0, 0], [0.25, -35], [0.4, 0], [1, 0]], u);
                    theta = keys([[0, 100], [0.25, -160], [0.4, -180], [1, -180]], u);
                }
                ring(ctx, axis, theta, d[1]);
            }
        }

        // tick
        const tk = 1 - Math.pow(1 - clamp((t - 1.0) / 0.5), 3);
        if (tk > 0) {
            ctx.strokeStyle = rgb(1); ctx.lineWidth = 4;
            const L1 = 14.14, L2 = 32.02, d = tk * (L1 + L2);
            ctx.beginPath(); ctx.moveTo(25, 45);
            if (d <= L1) ctx.lineTo(25 + d * 0.7071, 45 + d * 0.7071);
            else { ctx.lineTo(35, 55); const r = (d - L1) / L2; ctx.lineTo(35 + 20 * r, 55 - 25 * r); }
            ctx.stroke();
        }
    }
}
