import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "singletons"

// ddai hub (SUPER+P): chat history, jobs and actions, reminders and tasks.
PanelWindow {
    id: win
    signal done()
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.35)
    WlrLayershell.namespace: "ddglass-aihub"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    property int tab: 0
    readonly property var tabs: ["Sohbet", "İşlemler", "Hatırlatıcılar"]
    Component.onCompleted: { AiData.hubOpen = true; input.forceActiveFocus(); }
    Component.onDestruction: AiData.hubOpen = false

    function ago(t) {
        const s = Math.max(0, AiData.now - t);
        if (s < 60) return "az önce";
        if (s < 3600) return Math.floor(s / 60) + " dk önce";
        if (s < 86400) return Math.floor(s / 3600) + " sa önce";
        return Math.floor(s / 86400) + " gün önce";
    }
    function clock(t) { return Qt.formatTime(new Date(t * 1000), "HH:mm"); }
    function send() {
        const t = input.text.trim();
        if (!t) return;
        AiData.run(["text", t]);
        input.text = "";
    }

    MouseArea { anchors.fill: parent; onClicked: win.done() }
    Keys.onEscapePressed: win.done()

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(760, parent.width - 60); height: Math.min(640, parent.height - 80)
        radius: 26; color: Qt.rgba(0.05, 0.05, 0.06, 0.97); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.1)
        MouseArea { anchors.fill: parent }
        scale: 0.96; opacity: 0
        Component.onCompleted: { scale = 1; opacity = 1; }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 180 } }

        // header: tabs
        Row {
            id: head
            x: 22; y: 18; spacing: 8
            Repeater {
                model: win.tabs
                Rectangle {
                    height: 32; width: tl.implicitWidth + 30; radius: 16
                    color: win.tab === index ? Theme.accent : tma.containsMouse ? Theme.cardHover : Theme.card
                    Text { id: tl; anchors.centerIn: parent; text: modelData; color: win.tab === index ? Theme.accentText : Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium }
                    MouseArea { id: tma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.tab = index }
                }
            }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 22; y: 18; spacing: 8
            Rectangle {
                height: 32; width: 130; radius: 16; color: fa.containsMouse ? Theme.cardHover : Theme.card
                Text { anchors.centerIn: parent; text: "Ekranı temizle"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                MouseArea { id: fa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: AiData.clearScreen() }
            }
            Rectangle {
                height: 32; width: 32; radius: 16; color: xa.containsMouse ? Theme.cardHover : Theme.card
                Text { anchors.centerIn: parent; text: "✕"; color: Theme.fg; font.pixelSize: 13 }
                MouseArea { id: xa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.done() }
            }
        }

        // ---------------------------------------------------- chat
        Item {
            visible: win.tab === 0
            x: 22; y: 66; width: parent.width - 44; height: parent.height - 66 - 16
            // sessions: each chat is its own workspace
            Rectangle {
                id: side
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                width: 190; radius: 16; color: Qt.rgba(1, 1, 1, 0.03)
                Rectangle {
                    id: newb
                    x: 8; y: 8; width: parent.width - 16; height: 34; radius: 12; color: nba.containsMouse ? Theme.cardHover : Theme.accent
                    Text { anchors.centerIn: parent; text: "+  Yeni sohbet"; color: nba.containsMouse ? Theme.fg : Theme.accentText; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium }
                    MouseArea { id: nba; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { AiData.run(["session-new"]); input.forceActiveFocus(); } }
                }
                ListView {
                    anchors { left: parent.left; right: parent.right; top: newb.bottom; bottom: parent.bottom; margins: 8; topMargin: 8 }
                    clip: true; spacing: 4; model: AiData.sessions
                    delegate: Rectangle {
                        readonly property bool cur: modelData.id === AiData.sid
                        width: ListView.view.width; height: 34; radius: 10
                        color: cur ? Theme.card : sa.containsMouse ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                        Text { x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 34; elide: Text.ElideRight
                            text: modelData.title || "Yeni sohbet"; color: cur ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: 13 }
                        MouseArea { id: sa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { AiData.run(["session-switch", modelData.id]); input.forceActiveFocus(); } }
                        Text { visible: sa.containsMouse || xd.containsMouse; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                            text: "✕"; color: xd.containsMouse ? Theme.danger : Theme.dim; font.pixelSize: 12
                            MouseArea { id: xd; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: AiData.run(["session-del", modelData.id]) } }
                    }
                }
            }
            ListView {
                id: chatList
                anchors { left: side.right; leftMargin: 14; right: parent.right; top: parent.top; bottom: bar.top; bottomMargin: 10 }
                clip: true; spacing: 8; model: AiData.chat
                onCountChanged: Qt.callLater(positionViewAtEnd)
                Component.onCompleted: positionViewAtEnd()
                Text { visible: AiData.chat.length === 0; anchors.centerIn: parent; text: "Henüz sohbet yok.\nSağ Ctrl'ye basılı tutarak ya da aşağıya yazarak başla."; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; font.family: Theme.font; font.pixelSize: 14 }
                delegate: Item {
                    readonly property bool me: modelData.role === "user"
                    width: chatList.width; height: bub.height
                    Rectangle {
                        id: bub
                        anchors.right: parent.me ? parent.right : undefined
                        width: Math.min(parent.width * 0.78, bt.implicitWidth + 28); height: bt.implicitHeight + 24 + 14; radius: 16
                        color: parent.me ? Theme.accent : Theme.card
                        Text { id: bt; x: 14; y: 10; width: Math.min(chatList.width * 0.78 - 28, implicitWidth); text: modelData.text; wrapMode: Text.Wrap; textFormat: Text.PlainText
                            color: parent.parent.me ? Theme.accentText : Theme.fg; font.family: Theme.font; font.pixelSize: 14 }
                        Text { anchors.right: parent.right; anchors.rightMargin: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 5; text: win.clock(modelData.t)
                            color: parent.parent.me ? Qt.rgba(0, 0, 0, 0.45) : Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
                    }
                }
            }
            Rectangle {
                id: bar
                anchors { left: side.right; leftMargin: 14; right: parent.right; bottom: parent.bottom }
                height: 46; radius: 23; color: Theme.card; border.width: input.activeFocus ? 1 : 0; border.color: Theme.accent
                TextInput {
                    id: input
                    anchors.fill: parent; anchors.leftMargin: 20; anchors.rightMargin: 60
                    verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
                    color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.accentText
                    font.family: Theme.font; font.pixelSize: 15
                    onAccepted: win.send()
                    Text { visible: !input.text; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: "Bir şey yaz ve Enter'a bas…"; color: Theme.dim; font: input.font }
                }
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 17; color: Theme.accent
                    Text { anchors.centerIn: parent; text: "↑"; color: Theme.accentText; font.pixelSize: 16; font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.send() }
                }
            }
        }

        // ---------------------------------------------------- jobs + actions
        Flickable {
            visible: win.tab === 1
            x: 22; y: 66; width: parent.width - 44; height: parent.height - 66 - 16
            contentHeight: jcol.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { }
            Column {
                id: jcol
                width: parent.width - 8; spacing: 8
                Text { text: "İşler"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                Text { visible: AiData.jobs.length === 0; text: "İş yok."; color: Theme.dim; font.family: Theme.font; font.pixelSize: 13 }
                Repeater {
                    model: AiData.jobs.slice(0, 12)
                    Rectangle {
                        width: jcol.width; height: jt.implicitHeight + 24; radius: 14; color: Theme.card
                        Rectangle { x: 14; y: 16; width: 8; height: 8; radius: 4
                            color: modelData.state === "running" ? Theme.accent : modelData.state === "done" ? "#5ed68a" : Theme.danger
                            SequentialAnimation on opacity { running: modelData.state === "running"; loops: Animation.Infinite
                                NumberAnimation { to: 0.25; duration: 600 } NumberAnimation { to: 1; duration: 600 } } }
                        Column { id: jt; x: 34; y: 12; width: parent.width - 34 - (cx.visible ? 100 : 16); spacing: 3
                            Text { width: parent.width; text: modelData.prompt; elide: Text.ElideRight; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Medium }
                            Text { width: parent.width; visible: text !== ""; text: modelData.result || ""; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; color: Theme.dim; font.family: Theme.font; font.pixelSize: 12 }
                            Text { text: win.ago(modelData.t0); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
                        }
                        Rectangle { id: cx; visible: modelData.state === "running"; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 76; height: 28; radius: 14; color: cxa.containsMouse ? Theme.cardHover : Theme.faint
                            Text { anchors.centerIn: parent; text: "İptal"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12 }
                            MouseArea { id: cxa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: AiData.run(["cancel", modelData.id]) } }
                    }
                }
                Item { width: 1; height: 6 }
                Text { text: "Yapılan işlemler"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                Text { visible: AiData.actions.length === 0; text: "Kayıt yok."; color: Theme.dim; font.family: Theme.font; font.pixelSize: 13 }
                Repeater {
                    model: AiData.actions.slice(0, 40)
                    Rectangle {
                        width: jcol.width; height: at.implicitHeight + 16; radius: 10; color: Theme.card
                        Row { x: 12; y: 8; spacing: 10
                            Text { text: modelData.t.slice(11, 16); color: Theme.dim; font.family: Theme.mono; font.pixelSize: 11; width: 38 }
                            Text { text: modelData.tool; color: Theme.accent; font.family: Theme.mono; font.pixelSize: 11; width: 110; elide: Text.ElideRight }
                            Text { id: at; text: modelData.args; width: jcol.width - 12 - 38 - 110 - 30; elide: Text.ElideRight; maximumLineCount: 1; color: Theme.fg; font.family: Theme.mono; font.pixelSize: 11 }
                        }
                    }
                }
            }
        }

        // ---------------------------------------------------- reminders + tasks
        Flickable {
            visible: win.tab === 2
            x: 22; y: 66; width: parent.width - 44; height: parent.height - 66 - 16
            contentHeight: rcol.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: rcol
                width: parent.width - 8; spacing: 8
                Text { text: "Hatırlatıcılar"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                Text { visible: AiData.reminders.filter(r => r.kind === "reminder").length === 0; text: "Hatırlatıcı yok. \"30 dakika sonra su iç diye hatırlat\" de."; color: Theme.dim; font.family: Theme.font; font.pixelSize: 13 }
                Repeater {
                    model: AiData.reminders.filter(r => r.kind === "reminder")
                    Rectangle {
                        width: rcol.width; height: 52; radius: 14; color: Theme.card
                        opacity: modelData.done ? 0.5 : 1
                        Text { x: 16; y: 9; width: parent.width - 150; text: modelData.text; elide: Text.ElideRight; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14 }
                        Text { x: 16; y: 29; text: modelData.done ? "bitti" : (modelData.at > AiData.now ? Math.ceil((modelData.at - AiData.now) / 60) + " dk sonra · " + win.clock(modelData.at) : "zamanı geldi"); color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }
                        Text { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "Sil"; color: dl.containsMouse ? Theme.danger : Theme.dim; font.family: Theme.font; font.pixelSize: 12
                            MouseArea { id: dl; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: AiData.run(["reminder-del", modelData.id]) } }
                    }
                }
                Item { width: 1; height: 6 }
                Text { text: "Görevler"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                Text { visible: AiData.reminders.filter(r => r.kind === "task").length === 0; text: "Görev yok."; color: Theme.dim; font.family: Theme.font; font.pixelSize: 13 }
                Repeater {
                    model: AiData.reminders.filter(r => r.kind === "task")
                    Rectangle {
                        width: rcol.width; height: 46; radius: 14; color: Theme.card
                        Rectangle { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 5
                            color: modelData.done ? Theme.accent : "transparent"; border.width: 1.5; border.color: modelData.done ? Theme.accent : Theme.dim
                            Text { visible: modelData.done; anchors.centerIn: parent; text: "✓"; color: Theme.accentText; font.pixelSize: 12; font.weight: Font.Bold }
                            MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: AiData.run(["task-toggle", modelData.id]) } }
                        Text { x: 46; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 120; text: modelData.text; elide: Text.ElideRight; font.strikeout: modelData.done
                            color: modelData.done ? Theme.dim : Theme.fg; font.family: Theme.font; font.pixelSize: 14 }
                        Text { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "Sil"; color: dl2.containsMouse ? Theme.danger : Theme.dim; font.family: Theme.font; font.pixelSize: 12
                            MouseArea { id: dl2; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: AiData.run(["reminder-del", modelData.id]) } }
                    }
                }
            }
        }
    }
}
