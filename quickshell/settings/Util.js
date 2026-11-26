.pragma library
// "#rrggbbaa" (HyprGlass order) -> QML colour; plain #rrggbb passes through
function qc(h) {
    h = String(h);
    if (/^#[0-9a-f]{8}$/i.test(h))
        return Qt.rgba(parseInt(h.substr(1, 2), 16) / 255, parseInt(h.substr(3, 2), 16) / 255, parseInt(h.substr(5, 2), 16) / 255, parseInt(h.substr(7, 2), 16) / 255);
    return /^#[0-9a-f]{6}$/i.test(h) ? h : "transparent";
}
function validHex(h) { return /^#[0-9a-f]{6}([0-9a-f]{2})?$/i.test(String(h)); }
function alphaOf(h) { return /^#[0-9a-f]{8}$/i.test(String(h)) ? parseInt(String(h).substr(7, 2), 16) / 255 : 1; }
function fmt(it, v) {
    if (typeof v === "boolean") return v ? "on" : "off";
    if (it.type === "float") return Number(v).toFixed((it.step || 0.1) < 0.05 ? 2 : 1);
    return String(v);
}
function costColor(c) { return c === "high" ? "#ff6b5e" : c === "med" ? "#e0b050" : "#7fc29b"; }
