import QtQuick
import "singletons"

// The assistant's face expressions, drawn on a Canvas: happy, laugh, star (star eyes), love (hearts), sad, cry, angry,
// surprised, wink, sleepy, dizzy, cool. `emotion` = name, `s` = eye size in px. Repaints ~30 fps while shown.
Canvas {
    id: cv
    property string emotion: ""
    property real s: 30
    property color tint: "#cfe6ff"
    property real speed: 1
    property real t: 0                       // seconds since the expression started
    property double t0: 0

    readonly property var aliases: ({ heart: "love", hearts: "love", stars: "star", joy: "laugh", tired: "sleepy", shock: "surprised",
                                    smile: "happy", proud: "happy", glad: "happy", mad: "angry", tears: "cry", dizzy: "dizzy", shades: "cool" })
    readonly property string kind: aliases[emotion] || emotion
    readonly property var colors: ({ star: "#ffd84a", love: "#ff5c8a", angry: "#ff5b5b", sad: "#9db8e8", cry: "#9db8e8", dizzy: "#cfe6ff" })
    readonly property color col: colors[kind] ? colors[kind] : tint

    width: Math.round(s * 4.2); height: Math.round(s * 2.6)
    renderTarget: Canvas.Image
    visible: kind !== ""
    onKindChanged: { t0 = Date.now(); t = 0; requestPaint(); }
    Timer { interval: 33; repeat: true; running: cv.visible; onTriggered: { cv.t = (Date.now() - cv.t0) / 1000 * cv.speed; cv.requestPaint(); } }

    function heart(c, x, y, r) {
        c.beginPath();
        c.moveTo(x, y + r * 0.95);
        c.bezierCurveTo(x - r * 1.5, y - r * 0.1, x - r * 0.9, y - r * 1.15, x, y - r * 0.4);
        c.bezierCurveTo(x + r * 0.9, y - r * 1.15, x + r * 1.5, y - r * 0.1, x, y + r * 0.95);
        c.closePath(); c.fill();
    }
    function star(c, x, y, r, rot) {
        c.beginPath();
        for (let i = 0; i < 10; i++) {
            const a = rot - Math.PI / 2 + i * Math.PI / 5, rr = i % 2 === 0 ? r : r * 0.45;
            if (i === 0) c.moveTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr); else c.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr);
        }
        c.closePath(); c.fill();
    }
    function sparkle(c, x, y, r) {      // four-point twinkle
        c.beginPath();
        c.moveTo(x, y - r); c.quadraticCurveTo(x, y, x + r, y); c.quadraticCurveTo(x, y, x, y + r);
        c.quadraticCurveTo(x, y, x - r, y); c.quadraticCurveTo(x, y, x, y - r); c.fill();
    }
    function oval(c, x, y, rx, ry) { c.beginPath(); c.ellipse(x - rx, y - ry, rx * 2, ry * 2); c.fill(); }
    function arc(c, x, y, r, a0, a1, w) {
        c.lineWidth = w; c.lineCap = "round"; c.beginPath(); c.arc(x, y, r, a0, a1); c.stroke();
    }
    // pill-like eye with a slanted lid: dir +1 angry (inner end low), -1 sad (inner end high); side -1 left eye, +1 right eye
    function lidEye(c, x, y, r, dir, side) {
        c.save();
        const inner = y - r * (dir > 0 ? 0.0 : 0.95), outer = y - r * (dir > 0 ? 0.95 : 0.0);   // height of the lid line at each end
        c.beginPath();
        c.moveTo(x + side * r * 2, outer - (outer - inner) * 0.5 * 0);
        c.lineTo(x - side * r * 2, inner);
        c.lineTo(x - side * r * 2, y + r * 3); c.lineTo(x + side * r * 2, y + r * 3); c.closePath(); c.clip();
        oval(c, x, y, r * 0.72, r * 1.05);
        c.restore();
    }
    function tear(c, x, y, r, ph) {      // falling tear drop
        const p = ph % 1, yy = y + p * r * 2.4, a = p < 0.15 ? p / 0.15 : (1 - p) / 0.85 + 0.15;
        c.globalAlpha = Math.max(0, Math.min(1, a)) * 0.95; c.fillStyle = "#8fd0ff";
        c.beginPath(); c.moveTo(x, yy - r * 0.32); c.quadraticCurveTo(x + r * 0.28, yy + r * 0.02, x, yy + r * 0.24);
        c.quadraticCurveTo(x - r * 0.28, yy + r * 0.02, x, yy - r * 0.32); c.fill(); c.globalAlpha = 1;
    }

    onPaint: {
        const c = getContext("2d");
        c.reset();
        c.clearRect(0, 0, width, height);
        if (kind === "") return;
        const r = s * 0.5, gap = s * 0.95, cy = height / 2, cxL = width / 2 - gap, cxR = width / 2 + gap;
        const intro = 1 - Math.exp(-t * 9);              // pop-in
        c.fillStyle = col; c.strokeStyle = col;
        c.translate(width / 2, cy); c.scale(0.55 + 0.45 * intro, 0.55 + 0.45 * intro); c.translate(-width / 2, -cy);
        const bob = Math.sin(t * 7) * r * 0.06;

        if (kind === "happy" || kind === "laugh") {
            const laugh = kind === "laugh", sh = laugh ? Math.sin(t * 22) * r * 0.05 : 0, dy = laugh ? Math.abs(Math.sin(t * 9)) * -r * 0.18 : bob;
            for (const x of [cxL, cxR]) arc(c, x + sh, cy + r * 0.3 + dy, r * 0.78, Math.PI * 1.08, Math.PI * 1.92, r * 0.36);
            c.globalAlpha = 0.45 + 0.1 * Math.sin(t * 5); c.fillStyle = "#ff7aa8";
            oval(c, cxL - r * 0.5, cy + r * 1.05 + dy, r * 0.5, r * 0.26); oval(c, cxR + r * 0.5, cy + r * 1.05 + dy, r * 0.5, r * 0.26);
            c.globalAlpha = 1;
            if (laugh) { tear(c, cxL - r * 0.7, cy + r * 0.2, r, t * 1.4); tear(c, cxR + r * 0.7, cy + r * 0.2, r, t * 1.4 + 0.5); }
        } else if (kind === "star") {
            const k = 1 + 0.13 * Math.sin(t * 8);
            star(c, cxL, cy, r * 1.05 * k, Math.sin(t * 3) * 0.28); star(c, cxR, cy, r * 1.05 * k, -Math.sin(t * 3) * 0.28);
            c.fillStyle = "#fff6c0";
            for (let i = 0; i < 4; i++) {
                const ph = (t * 1.6 + i * 0.25) % 1, a = ph < 0.5 ? ph * 2 : (1 - ph) * 2;
                const px = [cxL - r * 1.5, cxR + r * 1.5, cxL + r * 0.4, cxR - r * 0.2][i], py = [cy - r * 1.0, cy - r * 0.8, cy + r * 1.3, cy - r * 1.4][i];
                sparkle(c, px, py, r * 0.42 * a);
            }
        } else if (kind === "love") {
            const beat = 1 + 0.16 * Math.max(0, Math.sin(t * 9)) * Math.max(0, Math.sin(t * 9));
            heart(c, cxL, cy, r * 0.82 * beat); heart(c, cxR, cy, r * 0.82 * beat);
            c.fillStyle = "#ff9fbd";
            for (let i = 0; i < 3; i++) {   // little hearts floating up
                const ph = (t * 0.9 + i / 3) % 1; c.globalAlpha = 1 - ph;
                heart(c, width / 2 + (i - 1) * r * 1.5 + Math.sin(ph * 6 + i) * r * 0.3, cy - r * 0.9 - ph * r * 1.1, r * 0.22);
            }
            c.globalAlpha = 1;
        } else if (kind === "sad" || kind === "cry") {
            const droop = Math.sin(t * 2) * r * 0.04;
            lidEye(c, cxL, cy + r * 0.2 + droop, r, -1, -1); lidEye(c, cxR, cy + r * 0.2 + droop, r, -1, 1);
            tear(c, cxL - r * 0.1, cy + r * 0.7, r, t * 0.8);
            if (kind === "cry") { tear(c, cxR + r * 0.1, cy + r * 0.7, r, t * 1.1 + 0.3); tear(c, cxL + r * 0.2, cy + r * 0.7, r, t * 1.3 + 0.6); tear(c, cxR - r * 0.2, cy + r * 0.7, r, t * 0.9 + 0.8); }
        } else if (kind === "angry") {
            const sh = Math.sin(t * 30) * r * 0.025;
            lidEye(c, cxL + sh, cy + r * 0.1, r, 1, -1); lidEye(c, cxR + sh, cy + r * 0.1, r, 1, 1);
        } else if (kind === "surprised") {
            const pop = 1 + 0.12 * Math.exp(-t * 3) * Math.cos(t * 16);
            for (const x of [cxL, cxR]) {
                c.lineWidth = r * 0.24; c.beginPath(); c.arc(x, cy, r * 0.95 * pop, 0, Math.PI * 2); c.stroke();
                oval(c, x + Math.sin(t * 5) * r * 0.1, cy + Math.cos(t * 4) * r * 0.1, r * 0.3, r * 0.3);
            }
        } else if (kind === "wink") {
            const open = Math.sin(t * 2.2) > 0.9;
            arc(c, cxL, cy + r * 0.3 + bob, r * 0.78, Math.PI * 1.08, Math.PI * 1.92, r * 0.36);
            oval(c, cxR, cy, r * 0.72, open ? r * 0.2 : r * 1.12);
            c.fillStyle = "#ffd84a"; sparkle(c, cxR + r * 1.5, cy - r * 0.9, r * 0.45 * (0.6 + 0.4 * Math.sin(t * 7)));
        } else if (kind === "sleepy") {
            const br = Math.sin(t * 2) * r * 0.06;
            for (const x of [cxL, cxR]) arc(c, x, cy + br, r * 0.7, Math.PI * 0.12, Math.PI * 0.88, r * 0.3);
            c.font = "bold " + Math.round(r * 0.8) + "px sans-serif"; c.textAlign = "center";
            for (let i = 0; i < 3; i++) {
                const ph = (t * 0.55 + i / 3) % 1; c.globalAlpha = Math.sin(ph * Math.PI);
                c.font = "bold " + Math.round(r * (0.45 + ph * 0.6)) + "px sans-serif";
                c.fillText("z", cxR + r * 1.5 + ph * r * 0.8, cy - r * 0.2 - ph * r * 1.3);
            }
            c.globalAlpha = 1;
        } else if (kind === "dizzy") {
            for (const [x, dir] of [[cxL, 1], [cxR, -1]]) {
                c.lineWidth = r * 0.16; c.lineCap = "round"; c.beginPath();
                for (let a = 0; a <= Math.PI * 5; a += 0.2) {
                    const rr = r * 0.08 + a * r * 0.062, an = dir * (a - t * 7);
                    if (a === 0) c.moveTo(x + Math.cos(an) * rr, cy + Math.sin(an) * rr); else c.lineTo(x + Math.cos(an) * rr, cy + Math.sin(an) * rr);
                }
                c.stroke();
            }
        } else if (kind === "cool") {
            c.fillStyle = "#151b26"; c.strokeStyle = col; c.lineWidth = r * 0.12;
            for (const x of [cxL, cxR]) {
                c.beginPath(); c.roundedRect ? c.roundedRect(x - r * 1.05, cy - r * 0.6, r * 2.1, r * 1.3, r * 0.35, r * 0.35) : c.rect(x - r * 1.05, cy - r * 0.6, r * 2.1, r * 1.3);
                c.fill(); c.stroke();
            }
            c.beginPath(); c.moveTo(cxL + r * 1.05, cy - r * 0.2); c.lineTo(cxR - r * 1.05, cy - r * 0.2); c.stroke();
            const g = ((t * 0.7) % 1.6) - 0.3;                        // glare sweeping across
            c.strokeStyle = "#ffffff"; c.globalAlpha = 0.65; c.lineWidth = r * 0.14;
            for (const x of [cxL, cxR]) {
                const gx = x - r * 0.9 + g * r * 1.8;
                if (gx > x - r * 0.9 && gx < x + r * 0.7) { c.beginPath(); c.moveTo(gx, cy + r * 0.45); c.lineTo(gx + r * 0.35, cy - r * 0.4); c.stroke(); }
            }
            c.globalAlpha = 1;
        }
    }
}
