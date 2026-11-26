import QtQuick
import Quickshell
import Quickshell.Io
import "singletons"

// First-run setup of the assistant, shown inside the notch under the eyes:
// 1 its name, 2 your name, 3 gender + voice (tap a voice to hear it), 4 microphone (live level), 5 done.
FocusScope {
    id: root
    focus: true

    readonly property string ddai: Quickshell.env("HOME") + "/.local/bin/ddai"
    readonly property int last: 4
    readonly property var fVoices: ["Aoede", "Kore", "Zephyr", "Leda", "Sulafat", "Autonoe"]
    readonly property var mVoices: ["Charon", "Puck", "Fenrir", "Orus", "Algieba", "Achird"]

    property int step: 0
    property string gender: Config.aiGender === "male" ? "male" : "female"
    property string voice: gender === "male" ? "Charon" : "Aoede"
    property string mic: ""
    property var mics: []
    readonly property var voices: gender === "male" ? mVoices : fVoices
    readonly property string shownName: nameIn.text.trim() || "ddai"
    readonly property var micObj: mics.find(m => m.name === mic) || null

    function next() { if (step >= last) finish(); else step++; }
    function back() { if (step > 0) step--; }
    function finish() {
        Quickshell.execDetached([ddai, "finish", shownName, userIn.text.trim(), gender, voice, mic || "default"]);
        Ai.set("thinking", "");
    }
    function preview() { Quickshell.execDetached([ddai, "preview", voice]); }
    function pickGender(g) { if (gender === g) return; gender = g; voice = g === "male" ? mVoices[0] : fVoices[0]; preview(); }
    function pickVoice(v) { voice = v; preview(); }
    function pickMic(n) { mic = n; restartTest(); }
    function restartTest() { mt.running = false; mtGo.restart(); }

    onStepChanged: {
        if (step === 0) nameIn.input.forceActiveFocus();
        else if (step === 1) userIn.input.forceActiveFocus();
        else root.forceActiveFocus();
        if (step === 3) { micProc.running = true; restartTest(); }
        else mt.running = false;
    }
    Component.onCompleted: { nameIn.input.forceActiveFocus(); Quickshell.execDetached([ddai, "prefetch", gender]); }
    Component.onDestruction: { mt.running = false; Quickshell.execDetached([ddai, "stop"]); }

    Keys.onPressed: ev => {
        if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { next(); ev.accepted = true; }
        else if (ev.key === Qt.Key_Escape) { Ai.close(); ev.accepted = true; }
        else if (ev.key === Qt.Key_Left && step >= 2) { back(); ev.accepted = true; }
        else if (ev.key === Qt.Key_Right && step >= 2) { next(); ev.accepted = true; }
    }

    Process {
        id: micProc
        command: [root.ddai, "mics"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.mics = JSON.parse(text);
                    const d = root.mics.find(m => m.default) || root.mics[0];
                    if (d && root.mic === "") { root.mic = d.name; root.restartTest(); }
                } catch (e) {}
            }
        }
    }
    property string ready: ""
    Process { id: readyProc; command: [root.ddai, "ready"]; stdout: StdioCollector { onStreamFinished: { const p = text.trim().split(" "); root.ready = p[0] === p[1] ? "" : p[0] + "/" + p[1]; } } }
    Timer { interval: 1500; repeat: true; running: root.step === 2 && root.ready !== "done"; triggeredOnStart: true; onTriggered: readyProc.running = true }
    Process { id: mt; command: [root.ddai, "mictest", root.mic || "default"] }
    Timer { id: mtGo; interval: 200; onTriggered: mt.running = root.step === 3 }

    component Field: Rectangle {
        property alias text: ti.text
        property alias input: ti
        property string hint: ""
        signal submit()
        height: 40; radius: 12; color: Theme.card
        border.width: ti.activeFocus ? 1 : 0; border.color: Theme.accent
        TextInput {
            id: ti
            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.bg
            font.family: Theme.font; font.pixelSize: 15
            maximumLength: 24; selectByMouse: true; clip: true
            onAccepted: parent.submit()
            Text { visible: !ti.text; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: parent.parent.hint; color: Theme.dim; font: ti.font }
        }
    }
    component Chip: Rectangle {
        property string label: ""
        property bool on: false
        signal clicked()
        height: 30; width: chipText.implicitWidth + 28; radius: 15
        color: on ? Theme.accent : chipMa.containsMouse ? Theme.cardHover : Theme.card
        Behavior on color { ColorAnimation { duration: 120 } }
        Text { id: chipText; anchors.centerIn: parent; text: parent.label; color: parent.on ? Theme.bg : Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
        MouseArea { id: chipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }
    component Title: Text { color: Theme.fg; font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Medium }
    component Sub: Text { color: Theme.dim; font.family: Theme.font; font.pixelSize: 12; wrapMode: Text.WordWrap }

    // ---------------------------------------------------------------- steps
    Item {
        id: pages
        x: 30; width: parent.width - 60; height: parent.height - 60

        Item {   // 1: its name
            anchors.fill: parent; visible: opacity > 0; opacity: root.step === 0 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Title { id: t0; text: "Merhaba! Önce bana bir ad ver." }
            Sub { id: s0; y: 28; width: parent.width; text: "Bana bu adla seslenebilirsin. Sonradan SUPER+O > ddai'den değiştirebilirsin." }
            Field { id: nameIn; y: 74; width: parent.width; hint: "ddai"; text: Config.aiName === "ddai" ? "" : Config.aiName; onSubmit: root.next() }
        }
        Item {   // 2: your name
            anchors.fill: parent; visible: opacity > 0; opacity: root.step === 1 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Title { text: root.shownName + " ben. Peki sen kimsin?" }
            Sub { y: 28; width: parent.width; text: "Sana nasıl seslenmemi istersin?" }
            Field { id: userIn; y: 74; width: parent.width; hint: "Adın"; text: Config.aiUserName; onSubmit: root.next() }
        }
        Item {   // 3: gender + voice
            anchors.fill: parent; visible: opacity > 0; opacity: root.step === 2 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Title { text: "Sesimi seç" }
            Sub { y: 28; width: parent.width; text: root.ready ? "Sesler hazırlanıyor (" + root.ready + "), biraz bekle…" : "Bir sese dokun, nasıl konuştuğunu duyarsın." }
            Row {
                y: 62; spacing: 8
                Chip { label: "Kız"; on: root.gender === "female"; onClicked: root.pickGender("female") }
                Chip { label: "Erkek"; on: root.gender === "male"; onClicked: root.pickGender("male") }
            }
            Flow {
                y: 106; width: parent.width; spacing: 8
                Repeater { model: root.voices; Chip { label: modelData; on: root.voice === modelData; onClicked: root.pickVoice(modelData) } }
            }
        }
        Item {   // 4: microphone
            anchors.fill: parent; visible: opacity > 0; opacity: root.step === 3 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Title { text: "Mikrofonunu seç" }
            Sub { y: 28; width: parent.width; text: "Bir şey söyle: seçtiğin mikrofonun çubuğu oynamalı." }
            Column {
                y: 62; width: parent.width; spacing: 6
                Repeater {
                    model: root.mics
                    Rectangle {
                        readonly property bool sel: root.mic === modelData.name
                        width: parent.width; height: 44; radius: 12; color: sel ? Theme.cardHover : micMa.containsMouse ? Theme.card : "transparent"
                        border.width: sel ? 1 : 0; border.color: Theme.accent
                        Text { x: 14; y: 6; width: parent.width - 90; text: modelData.desc; elide: Text.ElideMiddle; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                        Text { x: 14; y: 22; text: modelData.muted ? "sessizde (seçersen açarım)" : modelData.default ? "sistem varsayılanı" : ""; color: modelData.muted ? Theme.danger : Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
                        Rectangle {   // live level of the selected mic
                            visible: parent.sel; x: 14; y: parent.height - 7; height: 3; radius: 1.5
                            width: Math.max(4, (parent.width - 28) * Math.min(1, Ai.level * 2.2)); color: Theme.accent
                            Behavior on width { NumberAnimation { duration: 70 } }
                        }
                        MouseArea { id: micMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pickMic(modelData.name) }
                    }
                }
            }
        }
        Item {   // 5: done
            anchors.fill: parent; visible: opacity > 0; opacity: root.step === 4 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Title { text: "Hazırım!" }
            Sub {
                y: 30; width: parent.width; lineHeight: 1.3
                text: "Ad: " + root.shownName + (userIn.text.trim() ? "\nSana: " + userIn.text.trim() : "") + "\nSes: " + root.voice + "\nMikrofon: " + (root.micObj ? root.micObj.desc : "varsayılan")
                    + "\n\nKonuşmak için sağ Ctrl'ye basılı tut, bırakınca cevaplarım."
            }
        }
    }

    // ---------------------------------------------------------------- bottom bar
    Item {
        x: 30; width: parent.width - 60; height: 32; y: parent.height - 44
        Chip { visible: root.step > 0; label: "Geri"; onClicked: root.back() }
        Row {
            anchors.centerIn: parent; spacing: 6
            Repeater { model: root.last + 1; Rectangle { width: index === root.step ? 16 : 6; height: 6; radius: 3; color: index === root.step ? Theme.accent : Theme.card; Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } } }
        }
        Chip { anchors.right: parent.right; on: true; label: root.step === root.last ? "Bitir" : "Devam"; onClicked: root.next() }
    }
}
