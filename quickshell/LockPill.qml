import QtQuick
import "singletons"

// Design 3, "pill": clock and date bottom-left like a phone lock, a dark glass pill in the middle with the
// padlock, user and password dots. Unlock: the pill's content gives way to the Face ID sequence.
LockCore {
    id: core
    Column {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 72; bottomMargin: 96 }
        spacing: 0
        Text {
            text: Qt.formatDate(core.now, "dddd, d MMMM"); visible: Config.lockDate; color: Qt.rgba(1, 1, 1, 0.8)
            font.family: Theme.font; font.pixelSize: 22; font.weight: Font.Medium
        }
        Text {
            text: Qt.formatTime(core.now, Config.clock24 ? "HH:mm" : "h:mm"); color: "white"
            font.family: Theme.font; font.pixelSize: 150; font.weight: Font.Thin; font.letterSpacing: -6
        }
    }
    Rectangle {
        id: pill
        width: 340; height: 64; radius: 32
        x: (core.width - width) / 2; y: core.height * 0.42
        color: Qt.rgba(0, 0, 0, 0.55)
        border.width: 1; border.color: core.failed ? Qt.rgba(1, 0.42, 0.37, 0.8) : Qt.rgba(1, 1, 1, 0.14)
        Behavior on border.color { ColorAnimation { duration: 200 } }
        transform: Translate { id: sh }
        Item {
            anchors.fill: parent
            opacity: core.ok ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 250 } }
            Padlock { id: lk; ok: core.ok; failed: core.failed; size: 0.62; anchors { left: parent.left; leftMargin: 26; verticalCenter: parent.verticalCenter } }
            Text {
                anchors { left: lk.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
                text: core.user; color: Qt.rgba(1, 1, 1, 0.55); visible: core.password.length === 0 && !core.failed
                font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Medium
            }
            Status { core: core; id: st; anchors { left: lk.right; right: parent.right; verticalCenter: parent.verticalCenter }
                visible: core.password.length > 0 || core.failed || core.busy }
        }
        FaceId { anchors.centerIn: parent; sc: 0.75; showFace: false; t: core.faceT }
    }
    Connections { target: core; function onShaken() { shk.restart(); } }
    SequentialAnimation { id: shk
        NumberAnimation { target: sh; property: "x"; to: -12; duration: 60 }
        NumberAnimation { target: sh; property: "x"; to: 9; duration: 80 }
        NumberAnimation { target: sh; property: "x"; to: -4; duration: 80 }
        NumberAnimation { target: sh; property: "x"; to: 0; duration: 80 } }
    Hint { core: core }
}
