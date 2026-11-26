pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Settings live in ~/.config/ddglass/settings.json (edited by the `ddglass` CLI).
Singleton {
    id: root
    property string accent: adapter.accent
    property real opacity: adapter.opacity
    property int idleWidth: adapter.idleWidth
    property int idleHeight: adapter.idleHeight
    property int openWidth: adapter.openWidth
    property int openHeight: adapter.openHeight
    property int topGap: adapter.topGap
    property int closeDelay: adapter.closeDelay
    property bool clock24: adapter.clock24
    property bool seconds: adapter.seconds
    property bool animations: adapter.animations
    property bool notifications: adapter.notifications
    property string terminal: adapter.terminal
    property string search: adapter.search
    property string wallDir: adapter.wallDir
    property bool invertScroll: adapter.invertScroll
    property int swipeDistance: adapter.swipeDistance
    property bool liveActivities: adapter.liveActivities
    property bool sounds: adapter.sounds
    property real soundVolume: adapter.soundVolume
    property real lockBlur: adapter.lockBlur
    property real lockDim: adapter.lockDim
    property bool lockDate: adapter.lockDate
    property bool lockGreeting: adapter.lockGreeting
    property bool lockHint: adapter.lockHint
    property bool lockSatellites: adapter.lockSatellites
    property string lockMessage: adapter.lockMessage
    property bool lockCaps: adapter.lockCaps
    property string lockStyle: adapter.lockStyle
    property real lockClockSize: adapter.lockClockSize
    property real lockClockStretch: adapter.lockClockStretch
    property int lockClockWeight: adapter.lockClockWeight
    property real lockClockGlass: adapter.lockClockGlass
    property real lockClockRefract: adapter.lockClockRefract
    property real lockClockY: adapter.lockClockY
    property string launcherStyle: adapter.launcherStyle
    property string launcherAnim: adapter.launcherAnim
    property int launcherWidth: adapter.launcherWidth
    property string wallTransition: adapter.wallTransition
    property real wallDuration: adapter.wallDuration
    property string lockQuote: adapter.lockQuote
    property bool lockMusic: adapter.lockMusic
    property bool lockLyrics: adapter.lockLyrics
    property string notchScreen: adapter.notchScreen
    property string aiName: adapter.aiName
    property string aiGender: adapter.aiGender
    property string aiEyeStyle: adapter.aiEyeStyle
    property string aiEyeColor: adapter.aiEyeColor
    property real aiEyeSize: adapter.aiEyeSize
    property bool aiLashes: adapter.aiLashes
    property string aiUserName: adapter.aiUserName
    property bool aiSpeak: adapter.aiSpeak
    property bool aiSetup: adapter.aiSetup
    property string aiIdle: adapter.aiIdle
    property string aiViz: adapter.aiViz
    property string aiVizColor: adapter.aiVizColor
    property int aiBars: adapter.aiBars
    property string aiPanel: adapter.aiPanel
    property real aiSpeed: adapter.aiSpeed
    property bool aiEmotes: adapter.aiEmotes
    property real aiEmoteSecs: adapter.aiEmoteSecs
    property bool aiCards: adapter.aiCards
    property int aiCardSecs: adapter.aiCardSecs
    property int aiCardMax: adapter.aiCardMax
    property bool automount: adapter.automount
    property bool liveWorkspace: adapter.liveWorkspace
    property bool liveMusic: adapter.liveMusic
    property bool liveCharger: adapter.liveCharger
    property bool liveRecording: adapter.liveRecording
    property real toastSeconds: adapter.toastSeconds
    property bool dndDefault: adapter.dndDefault
    property string recAudio: adapter.recAudio
    property bool lockWidgetWeather: adapter.lockWidgetWeather
    property bool lockWidgetBattery: adapter.lockWidgetBattery
    property bool lockWidgetMedia: adapter.lockWidgetMedia
    property bool lockWidgetCalendar: adapter.lockWidgetCalendar
    property bool lockWidgetNotifs: adapter.lockWidgetNotifs
    property string weatherCity: adapter.weatherCity
    property string weatherUnit: adapter.weatherUnit

    FileView {
        path: Quickshell.env("HOME") + "/.config/ddglass/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: adapter
            property string accent: "#9fd8ff"
            property real opacity: 1.0
            property int idleWidth: 124
            property int idleHeight: 30
            property int openWidth: 520
            property int openHeight: 290
            property int topGap: 0
            property int closeDelay: 40
            property bool clock24: true
            property bool seconds: false
            property bool animations: true
            property bool notifications: true
            property string terminal: "kitty"
            property string search: "https://www.google.com/search?q="
            property string wallDir: "~/Pictures/Wallpapers"
            property bool invertScroll: false
            property int swipeDistance: 110
            property bool liveActivities: true
            property bool sounds: true
            property real soundVolume: 0.6
            property real lockBlur: 1.0
            property real lockDim: 0.18
            property bool lockDate: true
            property bool lockGreeting: true
            property bool lockHint: true
            property bool lockSatellites: true
            property string lockMessage: ""
            property bool lockCaps: true
            property string lockStyle: "notch"
            property string launcherStyle: "fog"
            property string launcherAnim: "spring"
            property int launcherWidth: 540
            property string wallTransition: "grow"
            property real wallDuration: 1.0
            property string lockQuote: "A bad start isn't a bad finish."
            property bool lockMusic: true
            property bool lockLyrics: true
            property string notchScreen: "primary"
            property string aiName: "ddai"
            property string aiGender: "female"
            property string aiEyeStyle: "pill"
            property string aiEyeColor: "#cfe6ff"
            property real aiEyeSize: 1.0
            property bool aiLashes: true
            property string aiUserName: ""
            property bool aiSpeak: true
            property bool aiSetup: false
            property string aiIdle: "clock"
            property string aiViz: "bars"
            property string aiVizColor: "#cfe6ff"
            property int aiBars: 14
            property string aiPanel: "normal"
            property real aiSpeed: 1.0
            property bool aiEmotes: true
            property real aiEmoteSecs: 3.5
            property bool aiCards: true
            property int aiCardSecs: 1
            property int aiCardMax: 4
            property bool automount: true
            property bool liveWorkspace: true
            property bool liveMusic: true
            property bool liveCharger: true
            property bool liveRecording: true
            property real toastSeconds: 4.5
            property bool dndDefault: false
            property string recAudio: "output"
            property bool lockWidgetWeather: true
            property bool lockWidgetBattery: true
            property bool lockWidgetMedia: true
            property bool lockWidgetCalendar: true
            property bool lockWidgetNotifs: true
            property string weatherCity: ""
            property string weatherUnit: "C"
            property real lockClockSize: 1.0
            property real lockClockStretch: 1.35
            property int lockClockWeight: 700
            property real lockClockGlass: 0.55
            property real lockClockRefract: 0.6
            property real lockClockY: 0.0
        }
    }
}
