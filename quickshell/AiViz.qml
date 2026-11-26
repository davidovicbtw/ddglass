import QtQuick
import "singletons"
// Voice visualiser: bars | dots | wave. `levels` come from the ddai FIFO; `thinking` plays a calm wave instead.
Item {
    id: root
    property var levels: Ai.levels
    property int count: Config.aiBars
    property string style: Config.aiViz
    property color color: Config.aiVizColor
    property bool thinking: false
    property real phase: 0
    readonly property real gap: style === "dots" ? 4 : 3

    NumberAnimation on phase { running: root.thinking && root.visible; loops: Animation.Infinite; from: 0; to: Math.PI * 2; duration: 1500 }

    function lv(i) {
        if (thinking) return 0.3 + 0.24 * Math.sin(phase - i * 0.6);
        const L = levels;
        if (!L || L.length === 0) return 0;
        const pos = count <= 1 ? 0 : i / (count - 1) * (L.length - 1);
        const a = Math.floor(pos), b = Math.min(L.length - 1, a + 1), f = pos - a;
        return L[a] * (1 - f) + L[b] * f;
    }

    Row {
        visible: root.style === "bars" || root.style === "dots"
        anchors.centerIn: parent
        spacing: root.gap
        Repeater {
            model: root.count
            Rectangle {
                readonly property real v: root.lv(index)
                readonly property real w: Math.max(3, (root.width - (root.count - 1) * root.gap) / root.count)
                width: w
                height: root.style === "dots" ? Math.max(w, Math.min(root.height, w + v * w * 1.6)) : Math.max(w, v * root.height)
                radius: root.style === "dots" ? width / 2 : w / 2
                color: root.color
                opacity: 0.45 + 0.55 * Math.min(1, v * 1.4)
                anchors.verticalCenter: parent.verticalCenter
                Behavior on height { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }
            }
        }
    }

    Canvas {
        id: cv
        visible: root.style === "wave"
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const n = 28, mid = height / 2, pts = [];
            for (let i = 0; i < n; i++) pts.push(Math.max(1.5, root.lv(i / (n - 1) * (root.count - 1)) * height * 0.5));
            ctx.beginPath();
            ctx.moveTo(0, mid);
            for (let i = 0; i < n; i++) ctx.lineTo(i / (n - 1) * width, mid - pts[i]);
            for (let i = n - 1; i >= 0; i--) ctx.lineTo(i / (n - 1) * width, mid + pts[i]);
            ctx.closePath();
            ctx.fillStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, 0.28);
            ctx.fill();
            ctx.lineWidth = 2; ctx.lineJoin = "round";
            ctx.strokeStyle = root.color;
            ctx.beginPath();
            for (let i = 0; i < n; i++) { const x = i / (n - 1) * width; if (i === 0) ctx.moveTo(x, mid - pts[i]); else ctx.lineTo(x, mid - pts[i]); }
            ctx.stroke();
            ctx.beginPath();
            for (let i = 0; i < n; i++) { const x = i / (n - 1) * width; if (i === 0) ctx.moveTo(x, mid + pts[i]); else ctx.lineTo(x, mid + pts[i]); }
            ctx.stroke();
        }
        Connections { target: root; function onLevelsChanged() { if (cv.visible) cv.requestPaint(); } function onPhaseChanged() { if (cv.visible) cv.requestPaint(); } }
    }
}
