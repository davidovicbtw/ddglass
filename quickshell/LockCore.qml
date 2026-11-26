import QtQuick
import QtQuick.Effects
import "singletons"

// Shared base of every ddglass lock design: state, keyboard, wallpaper, calm fades. Designs put their
// content inside (default property) and draw Face ID with `faceT` on unlock. No zooms, no springs.
Item {
    id: root
    property string wallpaper: ""
    property string shot: ""   // desktop grabbed just before locking
    property string user: ""
    property bool busy: false
    property bool demo: false
    property bool failed: false
    property bool ok: false
    property string password: ""
    property int tries: 0
    property date now: new Date()
    property real faceT: 0     // seconds into the Face ID sequence (0.3 .. 1.65 on unlock)
    property string phase: "rest"   // rest -> face -> out
    property bool quick: false      // skip the Face ID sequence: unlock straight into the fade-out
    property bool keepUi: false     // a design that lands on the real desktop keeps its content through "out"
    readonly property bool typing: password.length > 0 || busy
    default property alias content: ui.data
    signal submit(string password)
    signal dismissed()
    signal gone()
    signal shaken()
    focus: true

    Component.onCompleted: forceActiveFocus()
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

    function fail() { tries++; password = ""; failed = true; shaken(); failTimer.restart(); }
    function leave() {
        if (ok) return;
        ok = true;
        if (quick) { phase = "out"; doneTimer.start(); return; }
        phase = "face"; faceAnim.restart(); outTimer.start();
    }
    SequentialAnimation { id: faceAnim
        PauseAnimation { duration: 250 }
        NumberAnimation { target: root; property: "faceT"; from: 0.3; to: 1.65; duration: 1350 } }
    Timer { id: outTimer; interval: 1900; onTriggered: { root.phase = "out"; doneTimer.start(); } }
    Timer { id: doneTimer; interval: 550; onTriggered: root.gone() }
    Timer { id: failTimer; interval: 1500; onTriggered: root.failed = false }

    Keys.onPressed: event => {
        if (root.busy || root.ok) return;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.submit(root.password);
        } else if (event.key === Qt.Key_Backspace) {
            root.password = root.password.slice(0, -1);
        } else if (event.key === Qt.Key_Escape) {
            if (root.password.length) root.password = ""; else if (root.demo) root.dismissed();
        } else if (event.text.length > 0 && event.text.charCodeAt(0) >= 32 && !(event.modifiers & Qt.ControlModifier)) {
            root.password += event.text;
            root.failed = false;
        }
    }

    Rectangle { anchors.fill: parent; color: "#050506" }
    Image {
        id: bgImg
        anchors.fill: parent
        source: root.wallpaper ? "file://" + root.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: root.width; sourceSize.height: root.height
        visible: false
    }
    property Item bgBlurItem: bgBlur
    MultiEffect {
        id: bgBlur
        anchors.fill: parent
        source: bgImg
        autoPaddingEnabled: false
        blurEnabled: true; blurMax: 64
        property real p: root.phase === "out" ? 0 : 1
        Behavior on p { NumberAnimation { duration: 500; easing.type: Easing.InOutQuad } }
        blur: p * Config.lockBlur * 0.6
        brightness: -Config.lockDim * p
    }
    Rectangle {
        anchors.fill: parent
        opacity: root.phase === "out" ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 500 } }
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.25) }
            GradientStop { position: 0.5; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.4) }
        }
    }
    // the desktop: fades out when the lock appears, fades back in at the end
    Image {
        id: shotImg
        anchors.fill: parent
        source: root.shot ? "file://" + root.shot : ""
        fillMode: Image.Stretch
        cache: false
        property bool hold: true
        Component.onCompleted: hold = false
        visible: status === Image.Ready && opacity > 0.01
        opacity: root.phase === "out" ? 1 : hold ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.InOutQuad } }
    }

    Item {
        id: ui
        anchors.fill: parent
        property bool shown: false
        Component.onCompleted: shown = true
        opacity: (root.phase === "out" && !root.keepUi) || !shown ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutQuad } }
    }

    // ---- bottom: quote, song card (they fade with the lock)
    Item {
        anchors.fill: parent
        opacity: root.phase === "out" ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 400 } }
        Text {
            visible: Config.lockQuote !== ""
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 66 }
            width: Math.min(parent.width - 80, 640); horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: Config.lockQuote; color: "white"; opacity: 0.78
            font.family: Theme.font; font.pixelSize: 15; font.italic: true; font.letterSpacing: 0.3
        }
        LockMusic { core: root }
    }
}
