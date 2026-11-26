import QtQuick
import Quickshell.Bluetooth
import "../singletons"

Item {
    id: root
    readonly property var ad: Bluetooth.defaultAdapter
    readonly property int nConnected: ad ? ad.devices.values.filter(x => x.connected).length : 0
    Component.onCompleted: if (ad && ad.enabled) ad.discovering = true
    Component.onDestruction: if (ad) ad.discovering = false

    function glyph(ic) {
        if (!ic) return "";
        if (ic.indexOf("headset") >= 0 || ic.indexOf("headphone") >= 0) return "";
        if (ic.indexOf("keyboard") >= 0) return "";
        if (ic.indexOf("mouse") >= 0) return "";
        if (ic.indexOf("phone") >= 0) return "";
        if (ic.indexOf("audio") >= 0) return "";
        return "";
    }
    function pct(d) { return Math.round(d.battery * (d.battery <= 1 ? 100 : 1)); }

    component Round: Rectangle {
        property string glyph
        signal clicked()
        width: 26; height: 26; radius: 13; color: rma.containsMouse ? Theme.cardHover : Theme.card
        Text { anchors.centerIn: parent; text: parent.glyph; color: Theme.fg; font.family: Theme.icons; font.pixelSize: 10 }
        MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }

    Item {
        id: head
        width: parent.width; height: 26
        Round { glyph: ""; onClicked: Ui.sheet = "" }
        Text { x: 36; anchors.verticalCenter: parent.verticalCenter; text: "Bluetooth"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
        Text {
            anchors { right: sw.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            visible: !!root.ad && root.ad.enabled
            text: root.nConnected > 0 ? root.nConnected + " connected" : (root.ad && root.ad.discovering ? "Scanning…" : "Not connected")
            color: root.nConnected > 0 ? Theme.accent : Theme.dim; font.family: Theme.font; font.pixelSize: 10
        }
        Rectangle {
            id: sw
            visible: !!root.ad
            anchors { right: scan.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            width: 40; height: 22; radius: 11; color: root.ad && root.ad.enabled ? Theme.accent : Theme.faint
            Behavior on color { ColorAnimation { duration: 140 } }
            Rectangle { y: 3; x: root.ad && root.ad.enabled ? 21 : 3; width: 16; height: 16; radius: 8; color: root.ad && root.ad.enabled ? Theme.accentText : Theme.fg
                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
            MouseArea { anchors.fill: parent; onClicked: { root.ad.enabled = !root.ad.enabled; root.ad.discovering = root.ad.enabled; } }
        }
        Round { id: scan; anchors.right: parent.right; visible: !!root.ad && root.ad.enabled; glyph: ""; onClicked: root.ad.discovering = !root.ad.discovering }
    }

    ListView {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 8; bottom: parent.bottom }
        visible: !!root.ad && root.ad.enabled
        clip: true; spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.ad ? root.ad.devices : null
        delegate: Item {
            id: d
            required property var modelData
            readonly property bool shown: modelData.paired || modelData.connected || (modelData.name && modelData.name !== modelData.address.replace(/:/g, "-"))
            width: list.width
            height: shown ? 38 : 0
            visible: shown
            Rectangle {
                width: parent.width; height: 36; radius: 12
                color: ma.containsMouse ? Theme.card : "transparent"
                Text { id: ic; x: 10; anchors.verticalCenter: parent.verticalCenter; text: root.glyph(modelData.icon); font.family: Theme.icons; font.pixelSize: 12; color: modelData.connected ? Theme.accent : Theme.fg }
                Column {
                    anchors { left: ic.right; leftMargin: 12; right: tail.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 0
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.name || modelData.address; color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                    Text { width: parent.width; elide: Text.ElideRight; color: modelData.connected ? Theme.accent : Theme.dim; font.family: Theme.font; font.pixelSize: 9
                        text: modelData.pairing ? "Pairing…" : modelData.connected ? "Connected" : modelData.paired ? "Paired" : "Available" }
                }
                Row {
                    id: tail
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 9
                    Text { visible: modelData.batteryAvailable; text: " " + root.pct(modelData) + "%"; color: Theme.dim; font.family: Theme.mono; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        visible: modelData.paired; text: ""; color: Theme.dim; font.family: Theme.icons; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: modelData.forget() }
                    }
                }
                MouseArea {
                    id: ma; anchors.fill: parent; hoverEnabled: true; z: -1
                    onClicked: { if (modelData.connected) modelData.disconnect(); else if (modelData.paired) modelData.connect(); else modelData.pair(); }
                }
            }
        }
    }
    Text {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        visible: !root.ad || !root.ad.enabled
        horizontalAlignment: Text.AlignHCenter
        text: root.ad ? "Bluetooth is off" : "No Bluetooth adapter"
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 13
    }
}
