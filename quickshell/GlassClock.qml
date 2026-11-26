import QtQuick

// iOS 26 style liquid-glass clock. The session-lock surface is not a layer surface, so HyprGlass cannot
// touch it; the glass is computed here: digits are a lens over the blurred wallpaper (shaders/glassdigits.frag
// bends it along the border, splits colours slightly, adds a lit rim). All look values come in as plain
// properties, so this file also runs standalone for tests.
Item {
    id: clk
    property Item bgItem                 // blurred wallpaper (the whole lock surface)
    property string text: "10:45"
    property string family: "Inter"
    property real pixelSize: 200         // already includes the user's size setting
    property real stretch: 1.35          // vertical stretch (tall iOS digits)
    property int weight: 700
    property real glass: 0.55
    property real refraction: 0.6

    readonly property real pad: Math.max(6, pixelSize * 0.05)
    readonly property real edgePx: Math.max(3, pixelSize * 0.035)
    readonly property real cap: fm.capHeight > 1 ? fm.capHeight : pixelSize * 0.727
    readonly property real digitTop: fm.ascent - cap
    width: label.implicitWidth + pad * 2
    height: cap * stretch + pad * 2

    FontMetrics { id: fm; font: label.font }

    Item {
        id: maskItem
        anchors.fill: parent
        Text {
            id: label
            x: clk.pad
            y: clk.pad - clk.digitTop * clk.stretch
            text: clk.text
            color: "white"
            font.family: clk.family; font.pixelSize: clk.pixelSize; font.weight: clk.weight
            font.letterSpacing: -clk.pixelSize * 0.03
            transform: Scale { yScale: clk.stretch }
        }
    }
    property point org: Qt.point(0, 0)
    function syncOrigin() { if (bgItem) org = clk.mapToItem(bgItem, 0, 0); }
    onXChanged: syncOrigin(); onYChanged: syncOrigin(); onBgItemChanged: syncOrigin(); onParentChanged: syncOrigin()
    Component.onCompleted: { syncOrigin(); console.log('GCDBG', width, height, x, y, text, pixelSize, bgItem ? bgItem.width + 'x' + bgItem.height : 'nobg', org.x, org.y, 'shader', fx.status, fx.log); }

    Timer { interval: 1000; running: true; onTriggered: console.log('GCDBG2', clk.width, clk.height, clk.x, clk.y, clk.pixelSize, clk.stretch, clk.weight, clk.glass, clk.refraction, clk.bgItem ? clk.bgItem.width + 'x' + clk.bgItem.height : 'nobg', clk.org.x, clk.org.y, fx.width, fx.height, fx.visible, fx.status, fx.log, 'op', clk.opacity, clk.visible) }
    ShaderEffect {
        id: fx
        anchors.fill: parent
        visible: clk.bgItem !== null
        property var maskTex: ShaderEffectSource { sourceItem: maskItem; hideSource: true; smooth: true }
        property var bgTex: ShaderEffectSource { sourceItem: clk.bgItem; live: true; smooth: true }
        property vector2d itemSize: Qt.vector2d(width, height)
        property vector2d origin: Qt.vector2d(clk.org.x, clk.org.y)
        property vector2d screenSize: Qt.vector2d(clk.bgItem ? clk.bgItem.width : 1, clk.bgItem ? clk.bgItem.height : 1)
        property real refr: clk.refraction
        property real glass: clk.glass
        property real edgePx: clk.edgePx
        fragmentShader: Qt.resolvedUrl("shaders/glassdigits.frag.qsb")
    }
}
