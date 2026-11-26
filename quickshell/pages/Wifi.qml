import QtQuick
import "../singletons"

Item {
    id: root
    property string expanded: ""
    Component.onCompleted: { Net.refresh(); Net.scan(); }

    component Bars: Row {
        property int level: 0
        spacing: 2
        Repeater {
            model: 4
            Rectangle {
                required property int index
                width: 3; height: 4 + index * 3; radius: 1.5
                anchors.bottom: parent.bottom
                color: index < Math.ceil(parent.level / 25) ? Theme.fg : Theme.faint
            }
        }
    }
    component Round: Rectangle {
        property string glyph
        signal clicked()
        width: 26; height: 26; radius: 13; color: rma.containsMouse ? Theme.cardHover : Theme.card
        Text { anchors.centerIn: parent; text: parent.glyph; color: Theme.fg; font.family: Theme.icons; font.pixelSize: 10 }
        MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }

    // header: back, status, switch
    Item {
        id: head
        width: parent.width; height: 26
        Round { glyph: ""; onClicked: Ui.sheet = "" }
        Column {
            x: 36; anchors.verticalCenter: parent.verticalCenter
            Text { text: "Wi-Fi"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
        }
        Text {
            anchors { right: sw.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            visible: Net.enabled
            text: Net.busy ? "Connecting…" : Net.ssid !== "" ? "Connected · " + Net.signal + "%" : Net.wired ? "Ethernet" : "Not connected"
            color: Net.ssid !== "" ? Theme.accent : Theme.dim; font.family: Theme.font; font.pixelSize: 10
        }
        Rectangle {
            id: sw
            anchors { right: scan.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            width: 40; height: 22; radius: 11; color: Net.enabled ? Theme.accent : Theme.faint
            Behavior on color { ColorAnimation { duration: 140 } }
            Rectangle { y: 3; x: Net.enabled ? 21 : 3; width: 16; height: 16; radius: 8; color: Net.enabled ? Theme.accentText : Theme.fg
                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
            MouseArea { anchors.fill: parent; onClicked: Net.toggle() }
        }
        Round { id: scan; anchors.right: parent.right; glyph: ""; visible: Net.enabled; onClicked: Net.scan() }
    }
    Text {
        visible: Net.error !== ""
        anchors { top: head.bottom; topMargin: 4 }
        width: parent.width; elide: Text.ElideRight
        text: Net.error; color: Theme.danger; font.family: Theme.font; font.pixelSize: 10
    }

    ListView {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 8; bottom: parent.bottom }
        visible: Net.enabled
        clip: true; spacing: 2
        model: Net.networks
        boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: d
            required property var modelData
            readonly property bool open: root.expanded === modelData.ssid
            readonly property bool saved: Net.isKnown(modelData.ssid)
            width: list.width
            height: open ? 82 : 38
            clip: true
            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Rectangle {
                width: parent.width; height: 36; radius: 12
                color: rowMa.containsMouse ? Theme.card : "transparent"
                Text { id: ic; x: 10; anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: Theme.icons; font.pixelSize: 12; color: modelData.active ? Theme.accent : Theme.fg }
                Column {
                    anchors { left: ic.right; leftMargin: 12; right: tail.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 0
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.ssid; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                    Text { width: parent.width; elide: Text.ElideRight; color: modelData.active ? Theme.accent : Theme.dim; font.family: Theme.font; font.pixelSize: 9
                        text: (modelData.active ? (Net.busy ? "Connecting…" : "Connected") : d.saved ? "Saved" : modelData.secure ? "Secured" : "Open") + " · " + modelData.signal + "%" }
                }
                Row {
                    id: tail
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 9
                    Text { visible: modelData.active; text: "Disconnect"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: Net.disconnect() } }
                    Text { visible: modelData.secure && !modelData.active; text: ""; color: Theme.dim; font.family: Theme.icons; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                    Bars { level: modelData.signal; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        visible: d.saved; text: ""; color: Theme.dim; font.family: Theme.icons; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: Net.forget(modelData.ssid) }
                    }
                }
                MouseArea {
                    id: rowMa; anchors.fill: parent; hoverEnabled: true; z: -1
                    onClicked: {
                        if (modelData.active) return;
                        if (modelData.secure && !d.saved) { root.expanded = d.open ? "" : modelData.ssid; if (!d.open) pw.forceActiveFocus(); }
                        else Net.connectTo(modelData.ssid, "");
                    }
                }
            }
            Row {
                y: 42; x: 4; spacing: 8
                Rectangle {
                    width: d.width - 74; height: 30; radius: 15; color: Theme.card
                    TextInput {
                        id: pw
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: 12
                        clip: true
                        Text { visible: pw.text === ""; text: "Password"; color: Theme.dim; font: pw.font; anchors.verticalCenter: parent.verticalCenter }
                        onAccepted: { Net.connectTo(modelData.ssid, text); text = ""; root.expanded = ""; }
                        Keys.onEscapePressed: { text = ""; root.expanded = ""; }
                    }
                }
                Rectangle {
                    width: 56; height: 30; radius: 15; color: Theme.fg
                    Text { anchors.centerIn: parent; text: "Join"; color: Theme.accentText; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold }
                    MouseArea { anchors.fill: parent; onClicked: { Net.connectTo(modelData.ssid, pw.text); pw.text = ""; root.expanded = ""; } }
                }
            }
        }
    }
    Text {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        visible: !Net.enabled || list.count === 0
        horizontalAlignment: Text.AlignHCenter
        text: Net.enabled ? "No networks found" : "Wi-Fi is off"
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 13
    }
}
