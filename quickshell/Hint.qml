import QtQuick
import "singletons"

// Footer hint + battery corner shared by the designs.
Item {
    id: h
    required property var core
    anchors.fill: parent
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 }
        visible: Config.lockHint
        opacity: h.core.typing ? 0 : 0.5
        Behavior on opacity { NumberAnimation { duration: 200 } }
        text: "Type your password to unlock"; color: "white"; font.family: Theme.font; font.pixelSize: 13
    }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 28; bottomMargin: 24 }
        spacing: 7; visible: Sys.hasBattery; opacity: 0.8
        Text { anchors.verticalCenter: parent.verticalCenter; text: Math.round(Sys.percent) + "%"; color: "white"; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium }
        Text { anchors.verticalCenter: parent.verticalCenter; text: Sys.charging ? "" : ""; color: Sys.charging ? "#7ee787" : "white"; font.family: Theme.icons; font.pixelSize: 14 }
    }
}
