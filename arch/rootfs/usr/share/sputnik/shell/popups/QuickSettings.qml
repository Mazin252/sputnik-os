import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.common
import qs.ui

// Quick settings (reference 03).
Popup {
    id: pop
    name: "quicksettings"
    pw: 430
    ph: Math.min((item?.implicitHeight ?? 500), (screen?.height ?? 1080) - 130)
    anchors { top: true; right: !Lang.rtl; left: Lang.rtl }
    margins { top: 10; right: 12; left: 12 }
    content: Item {
        id: root
        implicitHeight: col.implicitHeight + 40
        property string sub: ""
        onSubChanged: { Net.scan(sub === "wifi"); Net.btBrowsing = sub === "bt" }
        Component.onCompleted: { Net.checkBt(); sub = Panels.page; Panels.page = "" }
        Component.onDestruction: { if (sub === "wifi") Net.scan(false); if (sub === "bt") Net.btBrowsing = false }

        component Tile: Rectangle {
            id: tl
            property string icon; property string title; property string state_; property bool on: false; property bool more: false; property bool can: true
            signal tapped(); signal opened()
            width: (col.width - 24) / 3; height: 104; radius: 17
            opacity: can ? 1 : 0.42
            color: on ? Theme.accent : tt.pressed ? Theme.press : tt.hot ? Theme.hover : Theme.fill
            border.width: 1; border.color: on ? Qt.rgba(1, 1, 1, 0.16) : Theme.line
            scale: tt.pressed ? 0.96 : 1
            Behavior on color { ColorAnimation { duration: Motion.hover } }
            Behavior on scale { NumberAnimation { duration: Motion.press } }
            Rectangle { width: 44; height: 44; radius: 22; color: tl.on ? Qt.rgba(1, 1, 1, 0.16) : Theme.fill; anchors.horizontalCenter: parent.horizontalCenter; y: 11
                Icon { anchors.centerIn: parent; name: tl.icon; size: 25; color: tl.on ? Theme.accentInk : Theme.text } }
            T { anchors.horizontalCenter: parent.horizontalCenter; y: 60; width: parent.width - 10; horizontalAlignment: Text.AlignHCenter; text: tl.title; size: 13; weight: 580; color: tl.on ? Theme.accentInk : Theme.text }
            T { anchors.horizontalCenter: parent.horizontalCenter; y: 78; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; text: tl.state_; size: 11; color: tl.on ? Theme.accentInk : Theme.text2; opacity: 0.9 }
            Tap { id: tt; anchors.fill: parent; enabled: tl.can; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => m.button === Qt.RightButton && tl.more ? tl.opened() : tl.tapped() }
            Btn { visible: tl.more && tl.can; size: 24; icon: "chevron_right"; round: true; anchors { right: parent.right; top: parent.top; margins: 4 } tint: tl.on ? Theme.accentInk : Theme.text2; onClicked: tl.opened() }
        }
        Flickable {
            anchors { fill: parent; margins: 20 }
            contentHeight: col.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: col
                width: parent.width
                spacing: 12
                // ---- sub pages
                Row { visible: root.sub !== ""; spacing: 8
                    Btn { size: 34; icon: "arrow_back"; kind: "fill"; onClicked: root.sub = "" }
                    T { height: 34; text: ({ wifi: qsTr("Wi-Fi"), bt: qsTr("Bluetooth"), audio: qsTr("Sound output"), mic: qsTr("Microphone"), rec: qsTr("Record the screen") })[root.sub] ?? ""; size: 17; weight: 620 } }
                Loader { visible: active; active: root.sub === "wifi"; width: parent.width; sourceComponent: WifiList { screenName: pop.mon } }
                Loader { visible: active; active: root.sub === "bt"; width: parent.width; sourceComponent: BtList { screenName: pop.mon } }
                Column {
                    visible: root.sub === "audio"; width: parent.width; spacing: 3
                    Repeater { model: ScriptModel { values: root.sub === "audio" ? Audio.sinks : [] }
                        Rectangle { required property var modelData; width: parent.width; height: 44; radius: 12; color: Audio.sink === modelData ? Theme.alpha(Theme.accent, 0.4) : sk.hot ? Theme.hover : "transparent"
                            Icon { anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; name: "headphones"; size: 20 } T { anchors.left: parent.left; anchors.leftMargin: 44; width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; text: modelData.description || modelData.name; size: 13 }
                            Tap { id: sk; anchors.fill: parent; onClicked: Audio.setSink(modelData) } } }
                }
                Column {
                    id: mics
                    visible: root.sub === "mic"; width: parent.width; spacing: 3
                    Repeater { model: ScriptModel { values: root.sub === "mic" ? Audio.sources : [] }
                        Rectangle { required property var modelData; width: parent.width; height: 44; radius: 12; color: Audio.source === modelData ? Theme.alpha(Theme.accent, 0.4) : mk.hot ? Theme.hover : "transparent"
                            Icon { anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; name: "mic"; size: 20 } T { anchors.left: parent.left; anchors.leftMargin: 44; width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; text: modelData.description || modelData.name; size: 13 }
                            Tap { id: mk; anchors.fill: parent; onClicked: Audio.setSource(modelData) } } }
                    Rowi { label: qsTr("Clean up my voice"); note: qsTr("Takes out fan, keyboard and room noise"); Toggle { on: Config.d.micClean; onToggled: v => Config.d.micClean = v } }
                    Rowi { label: qsTr("Test the microphone"); note: tryMic.running ? qsTr("Speak now. You hear it in 5 seconds.") : qsTr("Records 5 seconds and plays them back")
                        Btn { text: tryMic.running ? qsTr("Listening…") : qsTr("Test"); kind: "fill"; enabled: !tryMic.running; onClicked: tryMic.running = true } }
                    Process { id: tryMic; command: ["sh", "-c", 'f="$XDG_RUNTIME_DIR/sputnik-mic-test.wav"; timeout 5 pw-record --rate 48000 --channels 1 "$f"; pw-play "$f"; rm -f "$f"'] }
                }
                Column {
                    visible: root.sub === "rec"; width: parent.width; spacing: 3
                    Rowi { label: qsTr("Sound of games and programs"); Toggle { on: Config.d.recSound; onToggled: v => Config.d.recSound = v } }
                    Rowi { label: qsTr("My microphone too"); Toggle { on: Config.d.recMic; onToggled: v => Config.d.recMic = v } }
                    Row { spacing: 8; topPadding: 8
                        Btn { text: qsTr("Whole screen"); icon: "monitor"; kind: "fill"; size: 38; onClicked: { Panels.close(); Actions.record() } }
                        Btn { text: qsTr("Choose a part"); icon: "crop_free"; kind: "fill"; size: 38; onClicked: Snipper.start(true) } }
                }
                // ---- main page
                Grid {
                    visible: root.sub === ""; columns: 3; spacing: 12
                    Tile { visible: Net.hasWifi; icon: Net.wifiOn ? "wifi" : "wifi_off"; title: qsTr("Wi-Fi"); state_: !Net.wifiOn ? qsTr("Off") : Net.wifiNet ? Net.wifiNet.name : qsTr("Not connected"); on: Net.wifiOn; more: true; onTapped: Net.setWifi(!Net.wifiOn); onOpened: root.sub = "wifi" }
                    Tile { visible: !Net.hasWifi || (Net.wired?.connected ?? false); icon: "lan"; title: qsTr("Network"); state_: Net.wired?.connected ? qsTr("Wired") : qsTr("Disconnected"); on: Net.wired?.connected ?? false; onTapped: Actions.app("mission", "network") }
                    Tile { icon: Net.btOn ? "bluetooth" : "bluetooth_disabled"; title: qsTr("Bluetooth"); can: Net.hasBt; state_: !Net.hasBt ? qsTr("No adapter") : Net.btConnected.length ? Net.btConnected[0].name : Net.btOn ? qsTr("On") : qsTr("Off"); on: Net.btOn; more: Net.btOn; onTapped: Net.setBt(!Net.btOn); onOpened: root.sub = "bt" }
                    Tile { icon: "nightlight"; title: qsTr("Night Light"); state_: Config.d.nightLight ? qsTr("On") : qsTr("Off"); on: Config.d.nightLight; onTapped: Config.d.nightLight = !Config.d.nightLight }
                    Tile { icon: "sports_esports"; title: qsTr("Game Mode"); state_: Perf.game ? qsTr("On") : qsTr("Off"); on: Perf.game; onTapped: Perf.game = !Perf.game }
                    Tile { icon: "do_not_disturb_on"; title: qsTr("Do Not Disturb"); state_: Config.d.dnd ? qsTr("On") : qsTr("Off"); on: Config.d.dnd; onTapped: Config.d.dnd = !Config.d.dnd }
                    Tile { icon: "grid_view"; title: qsTr("Tiled windows"); state_: Config.d.tiling ? qsTr("On") : qsTr("Off"); on: Config.d.tiling; onTapped: { Config.d.tiling = !Config.d.tiling; Hypr.setTiling(Config.d.tiling) } }
                    Tile { icon: Theme.dark ? "dark_mode" : "light_mode"; title: qsTr("Theme"); state_: Theme.base.name; more: true; onTapped: { const l = Theme.themes, i = l.findIndex(t => t.id === Config.d.theme); Theme.apply(l[(i + 1) % l.length].id) } onOpened: { Panels.close(); Actions.app("settings", "themes") } }
                    Tile { visible: Net.hasWifi || Net.hasBt; icon: "airplanemode_active"; title: qsTr("Airplane"); state_: Actions.airplane ? qsTr("On") : qsTr("Off"); on: Actions.airplane; onTapped: Actions.setAirplane(!Actions.airplane) }
                    Tile { icon: "screenshot_monitor"; title: qsTr("Screenshot"); state_: qsTr("Choose a part"); more: true; onTapped: Snipper.start(false); onOpened: { Panels.close(); Actions.screenshot("delay") } }
                    Tile { icon: "videocam"; title: qsTr("Record"); state_: Actions.recording ? qsTr("Recording") : qsTr("Screen"); on: Actions.recording; more: !Actions.recording; onTapped: { Panels.close(); Actions.record() } onOpened: root.sub = "rec" }
                }
                Card {
                    visible: root.sub === ""; width: parent.width; height: sl.implicitHeight + 24; radius: 17
                    Column {
                        id: sl
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
                        spacing: 10
                        Row { width: parent.width; spacing: 14
                            Btn { size: 30; icon: Audio.icon; iconSize: 22; round: true; enabled: Audio.hasSink; onClicked: Audio.toggleMute() }
                            Slide { width: parent.width - 30 - 30 - 28; anchors.verticalCenter: parent.verticalCenter; value: Audio.muted ? 0 : Audio.volume; enabled: Audio.hasSink; onMoved: v => Audio.setVolume(v) }
                            Btn { size: 30; icon: "chevron_right"; round: true; enabled: Audio.sinks.length > 0; onClicked: root.sub = "audio" } }
                        Row { width: parent.width; spacing: 14; visible: Audio.hasSource
                            Btn { size: 30; icon: Audio.micMuted ? "mic_off" : "mic"; iconSize: 22; round: true; onClicked: Audio.toggleMic() }
                            Slide { width: parent.width - 30 - 30 - 28; anchors.verticalCenter: parent.verticalCenter; value: Audio.micMuted ? 0 : Audio.micVolume; onMoved: v => Audio.setMic(v) }
                            Btn { size: 30; icon: "chevron_right"; round: true; onClicked: root.sub = "mic" } }
                        Row { width: parent.width; spacing: 14; visible: Actions.canBrightness
                            Icon { width: 30; height: 30; name: "light_mode"; size: 22 }
                            Slide { width: parent.width - 30 - 30 - 28; anchors.verticalCenter: parent.verticalCenter; value: Actions.brightness; from: 0.02; onMoved: v => Actions.setBrightness(v) } }
                        Row { width: parent.width; spacing: 14
                            Icon { width: 30; height: 30; name: "blur_on"; size: 22 }
                            Slide { width: parent.width - 30 - 30 - 28; anchors.verticalCenter: parent.verticalCenter; from: 0.3; to: 1.7; value: 2 - Config.d.glass; onMoved: v => Config.d.glass = 2 - v } }
                    }
                }
                Card {
                    visible: root.sub === "" && Media.active; width: parent.width; height: 200; radius: 17
                    Loader { anchors.fill: parent; active: Media.active; sourceComponent: MediaCard {} }
                }
                Card {
                    id: pp
                    visible: root.sub === ""; width: parent.width; height: 62 + (open ? 92 : 0); radius: 17
                    property bool open: false
                    clip: true
                    Behavior on height { NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
                    Icon { anchors.left: parent.left; anchors.leftMargin: 18; y: 19; name: "bolt"; size: 24 }
                    T { anchors.left: parent.left; anchors.leftMargin: 58; y: 12; text: qsTr("Performance Profile"); size: 14; weight: 580 }
                    T { anchors.left: parent.left; anchors.leftMargin: 58; y: 32; text: Net.powerName + " · " + Perf.names[Perf.profile]; size: 12; dim: true }
                    Icon { anchors { right: parent.right; rightMargin: 18 } y: 20; name: "expand_more"; size: 22; rotation: pp.open ? 180 : 0; Behavior on rotation { NumberAnimation { duration: Motion.widget } } }
                    Tap { width: parent.width; height: 62; onClicked: pp.open = !pp.open }
                    Column { anchors.left: parent.left; anchors.leftMargin: 14; y: 66; width: parent.width - 28; spacing: 8
                        Row { spacing: 8; Repeater { model: [[PowerProfile.PowerSaver, qsTr("Saver")], [PowerProfile.Balanced, qsTr("Balanced")], [PowerProfile.Performance, qsTr("Performance")]]
                            Btn { required property var modelData; visible: modelData[0] !== PowerProfile.Performance || Net.hasPerformance; text: modelData[1]; kind: "fill"; size: 34; checked: Net.powerProfile === modelData[0]; onClicked: Net.setPower(modelData[0]) } } }
                        Row { spacing: 8; Repeater { model: [["full", qsTr("Full Glass")], ["balanced", qsTr("Balanced")], ["ultra", qsTr("Ultra Lite")]]
                            Btn { required property var modelData; text: modelData[1]; kind: "fill"; size: 34; checked: Perf.profile === modelData[0]; onClicked: Config.d.profile = modelData[0] } } } }
                }
                Row {
                    visible: root.sub === ""; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
                    Repeater { model: [["lock", () => { Panels.close(); LockState.locking = true }], ["power_settings_new", () => Panels.show("power")], ["restart_alt", () => Panels.show("power")], ["settings", () => { Panels.close(); Actions.app("settings") }]]
                        Btn { required property var modelData; size: 58; round: true; kind: "fill"; icon: modelData[0]; iconSize: 24; implicitWidth: 70; onClicked: modelData[1]() } }
                }
            }
        }
    }
}
