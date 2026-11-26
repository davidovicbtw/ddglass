import QtQuick
import "singletons"

// Design 2, "minimal": no card. Padlock, date and a huge thin clock centred on the blurred wallpaper,
// password dots right under it. Unlock: the clock gives way to the Face ID sequence in the middle.
LockCore {
    id: core
    Item {
        id: stack
        anchors.centerIn: parent
        width: 600; height: 360
        transform: Translate { id: sh }
        Item {
            anchors.fill: parent
            opacity: core.ok ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 250 } }
            Padlock { id: lk; ok: core.ok; failed: core.failed; size: 0.8; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top } }
            Text {
                id: dt
                anchors { horizontalCenter: parent.horizontalCenter; top: lk.bottom; topMargin: 16 }
                visible: Config.lockDate
                text: Qt.formatDate(core.now, "dddd, d MMMM"); color: Qt.rgba(1, 1, 1, 0.85)
                font.family: Theme.font; font.pixelSize: 22; font.weight: Font.Medium
            }
            Text {
                id: clk
                anchors { horizontalCenter: parent.horizontalCenter; top: dt.bottom; topMargin: -4 }
                text: Qt.formatTime(core.now, Config.clock24 ? "HH:mm" : "h:mm"); color: "white"
                font.family: Theme.font; font.pixelSize: 168; font.weight: Font.Thin; font.letterSpacing: -6
            }
            Status { core: core; width: parent.width; anchors { horizontalCenter: parent.horizontalCenter; top: clk.bottom; topMargin: 8 } }
        }
        FaceId { anchors.centerIn: parent; sc: 2.4; showFace: false; t: core.faceT }
    }
    Connections { target: core; function onShaken() { shk.restart(); } }
    SequentialAnimation { id: shk
        NumberAnimation { target: sh; property: "x"; to: -14; duration: 60 }
        NumberAnimation { target: sh; property: "x"; to: 10; duration: 80 }
        NumberAnimation { target: sh; property: "x"; to: -5; duration: 80 }
        NumberAnimation { target: sh; property: "x"; to: 0; duration: 80 } }
    Hint { core: core }
}
