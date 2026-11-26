import QtQuick
import Quickshell
import Quickshell.Io
import "singletons"

// ddai in the notch. Resting: just the eyes. Holding the key: the notch unfolds downwards into a square panel
// (eyes on top, your voice as a live visualiser under them). The answer unfolds wider, the visualiser
// then dances to the assistant's own voice.
Item {
    id: root
    property bool inAi: false          // the notch is in assistant mode
    property bool idleEyes: false      // resting notch shows only the eyes

    readonly property bool show: inAi || idleEyes
    readonly property string st: Ai.state
    readonly property bool panel: st === "listening" || st === "thinking"
    readonly property var sizes: Config.aiPanel === "compact" ? [210, 150] : Config.aiPanel === "large" ? [300, 240] : [250, 190]
    readonly property bool vizOn: Config.aiViz !== "off"
    readonly property string ddai: Quickshell.env("HOME") + "/.local/bin/ddai"
    readonly property real textTop: vizOn && Config.aiSpeak && st !== "error" && st !== "confirm" && st !== "password" ? 88 : 60

    // size the notch wants while in assistant mode (read by Island.qml)
    readonly property bool emoting: Config.aiEmotes && Ai.emotion !== ""
    readonly property real wantW: st === "emote" ? 190 : st === "setup" ? 440 : Ai.showsText ? 440 : sizes[0]
    readonly property real wantH: st === "emote" ? 82 : st === "setup" ? 350 : Ai.showsText ? Math.min(400, textTop + aiText.implicitHeight + (st === "confirm" ? 66 : st === "password" ? 76 : 22)) : sizes[1]

    // ---- eyes
    property real glance: 0            // idle: look around now and then
    property real look: 0              // thinking: look left and right
    property bool blink: false
    property real breath: 0
    readonly property real size: Config.aiEyeSize
    readonly property real base: !inAi ? 12 : st === "listening" ? 24 : st === "thinking" ? 20 : st === "speaking" ? 20 : st === "setup" ? 20 : st === "error" ? 8 : 17
    readonly property real react: (st === "listening" || st === "speaking") ? Ai.level * 11 + breath * 2 : 0
    readonly property string style: Config.aiEyeStyle
    readonly property real eyeH: (base + react) * size * (style === "sleepy" ? 0.6 : 1)
    // pill = exactly the proportions of the AiFace expressions (eye 0.69 x as wide as tall, centres 0.9 x eye height apart),
    // so the neutral eyes and every expression are the same eyes and morph without a jump
    readonly property real eyeW: (style === "round" ? 0.85 * (base + react) : style === "soft" ? base * 0.7 : (base + react) * 0.69) * size
    readonly property color eyeColor: st === "error" ? Theme.danger : Config.aiEyeColor
    readonly property real eyeCY: inAi ? 36 : Config.idleHeight / 2

    visible: opacity > 0.01
    opacity: show ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 160 / Config.aiSpeed } }

    HoverHandler { enabled: root.inAi; onHoveredChanged: Ai.hover = hovered }
    MouseArea {   // tap = dismiss; while it works, a tap cancels the task
        anchors.fill: parent; enabled: root.inAi && root.st !== "setup" && root.st !== "listening" && root.st !== "confirm" && root.st !== "password"
        onClicked: { if (root.st === "thinking") Quickshell.execDetached([root.ddai, "cancel"]); Ai.close(); }
    }

    // ---- keyboard: Enter = yes, Esc = no (no mouse needed); the sudo password is typed here, masked
    function answer(yes) {
        Quickshell.execDetached([ddai, "answer", yes ? "yes" : "no"]);
        Ai.set("thinking", yes ? "Tamam…" : "Vazgeçtim.");
    }
    function submitPassword() {
        passProc.running = true;
        passProc.write(pwIn.text + "\n");
        pwIn.text = "";
        Ai.set("thinking", "Şifre kontrol ediliyor…");
    }
    onStChanged: if (st === "confirm" || st === "password") focusT.restart()
    Timer { id: focusT; interval: 90; onTriggered: { if (root.st === "password") pwIn.forceActiveFocus(); else keyCatcher.forceActiveFocus(); } }
    Process { id: passProc; command: [root.ddai, "pass"]; stdinEnabled: true }
    Item {
        id: keyCatcher
        Keys.onPressed: ev => {
            if (root.st !== "confirm") return;
            if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { root.answer(true); ev.accepted = true; }
            else if (ev.key === Qt.Key_Escape) { root.answer(false); ev.accepted = true; }
        }
    }

    SequentialAnimation on look {
        running: root.inAi && root.st === "thinking"; loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 520; easing.type: Easing.InOutSine }
        NumberAnimation { to: -1; duration: 1040; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 520; easing.type: Easing.InOutSine }
    }
    SequentialAnimation on breath {
        running: root.inAi && (root.st === "listening" || root.st === "speaking"); loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 700; easing.type: Easing.InOutSine }
    }
    Timer {   // blink
        id: blinkT
        interval: 2800; repeat: true; running: root.show && root.st !== "error"
        onTriggered: { root.blink = true; interval = 2200 + Math.random() * 3200; blinkEnd.start(); }
    }
    Timer { id: blinkEnd; interval: 130; onTriggered: root.blink = false }
    Timer {   // glance around while waiting
        id: glanceT
        interval: 5200; repeat: true; running: root.show && !root.inAi
        onTriggered: { root.glance = (Math.random() < 0.5 ? -1 : 1) * (0.5 + Math.random() * 0.5); glanceBack.start(); interval = 4200 + Math.random() * 5000; }
    }
    Timer { id: glanceBack; interval: 1300; onTriggered: root.glance = 0 }
    onInAiChanged: glance = 0

    Row {
        id: eyes
        spacing: root.style === "pill" ? root.base * root.size * 0.24 : root.base * root.size * 0.8
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: (root.glance + root.look) * root.base * root.size * 0.5
        y: root.eyeCY - height / 2
        opacity: root.emoting ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 120 } }
        Behavior on y { NumberAnimation { duration: 460 / Config.aiSpeed; easing.type: Easing.OutQuint } }
        Behavior on anchors.horizontalCenterOffset { NumberAnimation { duration: 380 / Config.aiSpeed; easing.type: Easing.InOutQuad } }
        Repeater {
            model: 2
            Rectangle {
                width: root.eyeW
                height: root.blink ? 2 : root.eyeH
                radius: root.style === "soft" ? 4 : Math.min(width, height) / 2
                color: root.eyeColor
                anchors.verticalCenter: parent.verticalCenter
                Behavior on height { NumberAnimation { duration: root.blink ? 90 : 110; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 200 / Config.aiSpeed; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 200 } }
                // eyelashes (female): two short strokes flicking out of the top outer corner
                readonly property bool lashOn: Config.aiLashes && Config.aiGender === "female" && !root.blink && root.st !== "error" && root.eyeH > 9
                Rectangle {
                    visible: parent.lashOn; width: Math.max(4, root.eyeW * 0.5); height: 1.8; radius: 1; color: root.eyeColor
                    x: index === 0 ? -width + 1 : parent.width - 1; y: 1; rotation: index === 0 ? -38 : 38
                    transformOrigin: index === 0 ? Item.Right : Item.Left
                }
                Rectangle {
                    visible: parent.lashOn; width: Math.max(3.5, root.eyeW * 0.42); height: 1.8; radius: 1; color: root.eyeColor
                    x: index === 0 ? -width + 1 : parent.width - 1; y: Math.min(parent.height * 0.3, 7); rotation: index === 0 ? -12 : 12
                    transformOrigin: index === 0 ? Item.Right : Item.Left
                }
            }
        }
    }

    // ---- face expression (replaces the eyes for a few seconds)
    AiFace {
        emotion: root.emoting ? Ai.emotion : ""
        s: (root.st === "emote" ? 34 : Math.max(22, root.base / 1.05)) * root.size    // same eye size as the neutral eyes
        tint: root.eyeColor
        speed: Config.aiSpeed
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.eyeCY - height / 2 + (root.st === "emote" ? 4 : 0)
        opacity: root.show ? 1 : 0
    }

    // ---- listening / thinking: your voice
    AiViz {
        id: viz
        visible: opacity > 0.01 && root.vizOn
        opacity: root.panel ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 / Config.aiSpeed } }
        x: 28; width: root.wantW - 56
        y: 68; height: Math.max(30, root.wantH - 68 - 44)
        thinking: root.st === "thinking"
    }
    Text {
        opacity: root.panel ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 / Config.aiSpeed } }
        y: root.wantH - 32
        text: root.st === "listening" ? "Dinliyorum…" : (Ai.text !== "" ? Ai.text : "Düşünüyorum…")
        width: root.wantW - 40; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
        x: 20
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }

    // ---- answer: text, with the assistant's own voice dancing above it
    AiViz {
        visible: opacity > 0.01 && root.vizOn
        opacity: root.st === "speaking" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 / Config.aiSpeed } }
        x: (parent.width - 220) / 2; width: 220
        y: 58; height: 22
    }
    Text {
        id: aiText
        x: (root.wantW - 400) / 2
        y: root.textTop
        width: 400
        text: Ai.text
        opacity: Ai.showsText ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 / Config.aiSpeed } }
        color: Ai.state === "error" ? Theme.danger : Theme.fg
        textFormat: Text.MarkdownText
        wrapMode: Text.Wrap
        maximumLineCount: 15
        elide: Text.ElideRight
        font.family: Theme.font; font.pixelSize: 13; lineHeight: 1.15
    }

    // ---- the assistant asks before something risky
    Row {
        visible: opacity > 0.01
        opacity: root.st === "confirm" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 / Config.aiSpeed } }
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.wantH - 52; spacing: 12
        Repeater {
            model: [{ t: "Evet   ⏎", yes: true }, { t: "Hayır   Esc", yes: false }]
            Rectangle {
                width: 118; height: 34; radius: 17
                color: modelData.yes ? (ya.containsMouse ? Qt.lighter(Theme.accent, 1.15) : Theme.accent) : (ya.containsMouse ? Theme.cardHover : Theme.card)
                Behavior on color { ColorAnimation { duration: 120 } }
                Text { anchors.centerIn: parent; text: modelData.t; color: modelData.yes ? Theme.bg : Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium }
                MouseArea {
                    id: ya; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.answer(modelData.yes)
                }
            }
        }
    }

    // ---- sudo password
    Rectangle {
        visible: opacity > 0.01
        opacity: root.st === "password" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 / Config.aiSpeed } }
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.wantH - 58; width: 300; height: 38; radius: 19; color: Theme.card
        border.width: pwIn.activeFocus ? 1 : 0; border.color: Theme.accent
        TextInput {
            id: pwIn
            anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18
            verticalAlignment: TextInput.AlignVCenter
            echoMode: TextInput.Password; passwordCharacter: "•"
            color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.bg
            font.family: Theme.font; font.pixelSize: 16
            onAccepted: root.submitPassword()
            Keys.onEscapePressed: { text = ""; root.answer(false); }
        }
        Text { visible: !pwIn.text; anchors.centerIn: parent; text: "sudo şifresi"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 13 }
    }

    // ---- first run
    Loader {
        active: root.st === "setup"
        source: "AiSetup.qml"
        y: 62; width: root.wantW; height: root.wantH - 62
        opacity: active ? 1 : 0
    }
}
