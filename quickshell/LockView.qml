import QtQuick
import "singletons"

// Picks the lock design (setting lockStyle): notch | minimal | pill.
Item {
    id: w
    property string wallpaper: ""
    property string shot: ""
    property string user: ""
    property bool busy: false
    property bool demo: false
    property string password: ""
    signal submit(string password)
    signal dismissed()
    signal gone()
    function fail() { if (vl.item) vl.item.fail(); }
    function leave() { if (vl.item) vl.item.leave(); }
    onPasswordChanged: if (vl.item && vl.item.password !== password) vl.item.password = password

    Loader {
        id: vl
        anchors.fill: parent
        focus: true
        source: Config.lockStyle === "glass" ? "LockGlass.qml" : Config.lockStyle === "minimal" ? "LockMinimal.qml" : Config.lockStyle === "pill" ? "LockPill.qml" : "LockNotch.qml"
        onLoaded: { item.password = w.password; item.forceActiveFocus(); }
    }
    Binding { target: vl.item; property: "wallpaper"; value: w.wallpaper; when: vl.item }
    Binding { target: vl.item; property: "shot"; value: w.shot; when: vl.item }
    Binding { target: vl.item; property: "user"; value: w.user; when: vl.item }
    Binding { target: vl.item; property: "busy"; value: w.busy; when: vl.item }
    Binding { target: vl.item; property: "demo"; value: w.demo; when: vl.item }
    Connections { target: vl.item; function onSubmit(pw) { w.submit(pw); } function onDismissed() { w.dismissed(); } function onGone() { w.gone(); } }
}
