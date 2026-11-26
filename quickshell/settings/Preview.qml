import QtQuick
import Quickshell
import Quickshell.Io
import "../singletons"
import "Util.js" as U

// Simulated desktop: a glass window (an approximation: QML cannot draw HyprGlass), the notch in idle / peek / open,
// a toast and the OSD. Reads the pending values, so it follows the controls. The real effect is the demo window.
Item {
    id: pv
    property var vals: ({})
    property string state: "idle"
    property bool demoOn: false
    function g(k, d) { return vals[k] !== undefined ? vals[k] : d; }
    readonly property real k: 0.5     // preview scale for notch sizes

    Process { id: demoProc }
    function demo(on) {
        demoOn = on;
        demoProc.command = [Quickshell.env("HOME") + "/.local/bin/ddglass-glass", "demo", on ? "start" : "stop"];
        demoProc.running = true;
    }
    Component.onDestruction: if (demoOn) Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/ddglass-glass", "demo", "stop"])

    Text { text: "PREVIEW"; color: Theme.dim; font.family: Theme.mono; font.pixelSize: 9; font.letterSpacing: 1.5 }

    // desk
    Rectangle {
        id: desk
        y: 20; width: parent.width; height: 250; radius: 16; clip: true
        gradient: Gradient {
            GradientStop { position: 0; color: "#16315e" } GradientStop { position: 0.55; color: "#5b2a73" } GradientStop { position: 1; color: "#d9784f" } }
        // sample window
        Rectangle {
            id: win
            x: 22; y: 74; width: parent.width - 44; height: 150
            radius: Math.min(height / 2, Number(pv.g("rounding", 24)) * 0.7)
            readonly property real ta: U.alphaOf(pv.g("tint_color", "#ffffff10"))
            color: Qt.rgba(1, 1, 1, 0.06 + ta * 0.6 + Number(pv.g("blur_strength", 0.4)) * 0.03)
            opacity: Math.max(0.3, Number(pv.g("glass_opacity", 1)))
            border.width: 1 + Math.round(Number(pv.g("bevel_strength", 0.6)) * 1.5)
            border.color: Qt.rgba(1, 1, 1, 0.12 + Number(pv.g("fresnel_strength", 0.7)) * 0.4)
            Rectangle { // specular rim
                anchors { top: parent.top; topMargin: 2; horizontalCenter: parent.horizontalCenter }
                width: parent.width * 0.6; height: 2; radius: 1; color: Qt.rgba(1, 1, 1, 0.2 + Number(pv.g("specular_strength", 0.9)) * 0.5)
            }
            Column { x: 18; y: 22; spacing: 8
                Rectangle { width: 120; height: 7; radius: 3.5; color: Qt.rgba(1, 1, 1, 0.65) }
                Rectangle { width: 170; height: 7; radius: 3.5; color: Qt.rgba(1, 1, 1, 0.35) }
                Rectangle { width: 90; height: 7; radius: 3.5; color: Qt.rgba(1, 1, 1, 0.35) }
            }
        }
        // notch
        Rectangle {
            id: notch
            readonly property real ih: Number(pv.g("idleHeight", 30)) * pv.k
            readonly property real wantW: pv.state === "open" ? Number(pv.g("openWidth", 520)) * pv.k : pv.state === "peek" ? 410 * pv.k : Number(pv.g("idleWidth", 124)) * pv.k
            readonly property real wantH: pv.state === "open" ? Number(pv.g("openHeight", 290)) * pv.k : ih
            anchors.horizontalCenter: parent.horizontalCenter
            y: Number(pv.g("topGap", 0)) * pv.k
            width: wantW; height: wantH
            color: "#000000"          // the notch is always pitch black
            radius: Math.min(height / 2, 21)
            Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            Rectangle { visible: parent.y < 1; width: parent.width; height: parent.radius; color: parent.color }
            clip: true
            Text { visible: pv.state === "idle"; anchors.centerIn: parent; text: "21:47"; color: "#fff"; font.family: Theme.font; font.pixelSize: 8 }
            Row { visible: pv.state === "peek"; anchors.centerIn: parent; spacing: 6
                Repeater { model: 4; Rectangle { required property int index; width: 5; height: 5; radius: 2.5; color: index === 0 ? Theme.accent : "#55ffffff" } } }
            Item { visible: pv.state === "open"; anchors.fill: parent
                Text { x: 12; y: 8; text: "21:47"; color: "#fff"; font.family: Theme.mono; font.pixelSize: 22; font.weight: Font.Light }
                Column { x: 12; y: 46; spacing: 4
                    Repeater { model: 3; Rectangle { required property int index; width: 70; height: 8; radius: 4; color: index === 0 ? Theme.accent : "#22ffffff" } } }
                Row { anchors { left: parent.left; leftMargin: 12; bottom: parent.bottom; bottomMargin: 10 } spacing: 5
                    Repeater { model: 3; Rectangle { required property int index; width: 18; height: 18; radius: 6; color: "#16ffffff" } } }
            }
        }
        // idle / peek / open
        Row { anchors { bottom: parent.bottom; bottomMargin: 8; horizontalCenter: parent.horizontalCenter } spacing: 6
            Repeater { model: ["idle", "peek", "open"]
                Rectangle { required property string modelData; width: 46; height: 20; radius: 10
                    color: pv.state === modelData ? Theme.accent : "#33000000"
                    Text { anchors.centerIn: parent; text: modelData; color: pv.state === modelData ? Theme.accentText : "#fff"; font.family: Theme.font; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pv.state = modelData } } }
        }
    }

    // toast + OSD
    Rectangle { y: 282; width: parent.width; height: 46; radius: 23; color: "#000"
        Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; radius: 8; color: Theme.card }
        Column { x: 48; anchors.verticalCenter: parent.verticalCenter; spacing: 2
            Text { text: "Notification"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Medium }
            Text { text: "toast stays " + Number(pv.g("toastSeconds", 4.5)).toFixed(1) + " s"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 } }
    }
    Rectangle { y: 336; width: parent.width * 0.75; height: 30; radius: 15; color: "#000"; x: (parent.width - width) / 2
        Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: ""; color: Theme.fg; font.family: Theme.icons; font.pixelSize: 11 }
        Rectangle { x: 38; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 54; height: 4; radius: 2; color: Theme.faint
            Rectangle { width: parent.width * 0.6; height: 4; radius: 2; color: Theme.fg } } }

    Text { y: 374; width: parent.width; wrapMode: Text.WordWrap; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
        text: "The glass window above is an approximation. Glass and window values also apply live to the real desktop; Cancel puts them back." }
    Rectangle { y: 426; width: parent.width; height: 34; radius: 17; color: pv.demoOn ? Theme.accent : dma.containsMouse ? Theme.cardHover : Theme.card
        Text { anchors.centerIn: parent; text: pv.demoOn ? "Close demo window" : "Open live demo window"; color: pv.demoOn ? Theme.accentText : Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
        MouseArea { id: dma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pv.demo(!pv.demoOn) } }
}
