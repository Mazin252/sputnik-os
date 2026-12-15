//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.common
import qs.ui

// First run. Every step can be skipped.
ShellRoot {
    id: shell
    property int step: 0
    property bool live: false
    property var found: []
    readonly property int last: 6
    function finish() { Config.d.firstRunDone = true; Config.flush(); Qt.callLater(() => quit.start()) }
    Timer { id: quit; interval: 350; onTriggered: Qt.quit() }
    Component.onCompleted: Config.d.firstRunDone = true       // shown once, even if it is closed early
    Run { auto: true; command: ["test", "-d", "/run/archiso"]; onDone: (o, c) => shell.live = c === 0 }
    AppWindow {
        id: win
        name: qsTr("Welcome")
        iconName: "sputnik-welcome"
        w: 900; h: 620
        pages: [{ id: "main", name: qsTr("Welcome"), icon: "star", page: main }]
        Component { id: main; Item {
            id: root
            component Opt: Rectangle { id: op; property bool on: false; property string label; property string note; property string icon; signal tapped(); width: 240; height: 124; radius: 18; color: on ? Theme.alpha(Theme.accent, 0.4) : ot.hot ? Theme.hover : Theme.fill; border.width: on ? 2 : 1; border.color: on ? Theme.accent : Theme.line
                Icon { anchors.left: parent.left; anchors.leftMargin: 18; y: 18; size: 28; name: op.icon; color: op.on ? Theme.accent : Theme.text } T { anchors.left: parent.left; anchors.leftMargin: 18; y: 56; text: op.label; size: 15; weight: 620 } T { anchors.left: parent.left; anchors.leftMargin: 18; y: 78; width: parent.width - 32; text: op.note; size: 12; dim: true; wrapMode: Text.Wrap; maximumLineCount: 2 } Tap { id: ot; anchors.fill: parent; onClicked: op.tapped() } }
            component Head: Column { property string a; property string b; anchors.horizontalCenter: parent?.horizontalCenter; spacing: 6; T { anchors.horizontalCenter: parent.horizontalCenter; text: parent.a; size: 26; weight: 640 } T { anchors.horizontalCenter: parent.horizontalCenter; text: parent.b; size: 14; dim: true } Item { width: 1; height: 16 } }
            Item {
                anchors { fill: parent; bottomMargin: 76 }
                Loader {
                    id: ld
                    anchors.fill: parent
                    sourceComponent: [s0, s1, s2, s3, s4, s5, s6][shell.step]
                    onLoaded: en.restart()
                    transform: Translate { id: tr }
                    ParallelAnimation { id: en; NumberAnimation { target: ld; property: "opacity"; from: 0; to: 1; duration: Motion.slow } NumberAnimation { target: tr; property: "x"; from: 30; to: 0; duration: Motion.slow; easing.type: Easing.OutCubic } }
                }
            }
            Component { id: s0; Item { Column { anchors.centerIn: parent; spacing: 12
                Star { id: s; dim: 130; anchors.horizontalCenter: parent.horizontalCenter; NumberAnimation on scale { from: 0.6; to: 1; duration: 700; easing.type: Easing.OutCubic } }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: qsTr("Welcome to Sputnik"); size: 36; weight: 640; topPadding: 14 }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: shell.live ? qsTr("You are trying it from the install medium. Nothing on this computer changes until you install.") : qsTr("Let's set up your desktop. It takes about a minute."); size: 15; dim: true }
                Row { visible: shell.live; anchors.horizontalCenter: parent.horizontalCenter; topPadding: 14; Btn { text: qsTr("Install Sputnik OS"); icon: "download"; kind: "fill"; size: 42; onClicked: { Actions.app("installer"); shell.finish() } } } } } }
            Component { id: s1; Item { Column { anchors.centerIn: parent; spacing: 10; Head { a: qsTr("Language and keyboard"); b: qsTr("You can change both at any time from the top bar") }
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 12; bottomPadding: 10; Repeater { model: [["en", "English"], ["ar", "العربية"]]; Opt { required property var modelData; height: 92; icon: "language"; label: modelData[1]; note: ""; on: Lang.code === modelData[0]; onTapped: Lang.set(modelData[0]) } } }
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 12; Repeater { model: [["us", qsTr("English (US)")], ["gb", qsTr("English (UK)")], ["us,ara", qsTr("English + Arabic")]]; Opt { required property var modelData; height: 92; icon: "keyboard"; label: modelData[1]; note: ""; on: Config.d.kbLayout === modelData[0]; onTapped: Config.d.kbLayout = modelData[0] } } } } } }
            Component { id: s2; Item { Column { anchors.centerIn: parent; spacing: 10; Head { a: qsTr("Pick a theme"); b: qsTr("The desktop behind this window changes right away") }
                Grid { anchors.horizontalCenter: parent.horizontalCenter; columns: 5; spacing: 12; Repeater { model: Theme.themes; Item { required property var modelData; width: 148; height: 118
                    Round { width: 148; height: 88; radius: 14; source: "file://" + modelData.wallpaper; px: 220; Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border.width: Config.d.theme === modelData.id ? 3 : 1; border.color: Config.d.theme === modelData.id ? Theme.accent : Theme.line } } T { y: 94; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; size: 13 } Tap { anchors.fill: parent; onClicked: Theme.apply(modelData.id) } } } } } } }
            Component { id: s3; Item { Column { anchors.centerIn: parent; spacing: 10; Head { a: qsTr("Widgets"); b: qsTr("You can move, resize and add widgets later") }
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 12; Repeater { model: [["orbit", qsTr("Orbit"), qsTr("Clock, weather, system, media, tasks"), "widgets"], ["calm", qsTr("Calm"), qsTr("Just a clock, weather and media"), "schedule"], ["empty", qsTr("Empty"), qsTr("Only the wallpaper"), "wallpaper"]]; Opt { required property var modelData; icon: modelData[3]; label: modelData[1]; note: modelData[2]; on: modelData[0] === "empty" ? Widgets.current.length === 0 : Widgets.current.length === Widgets.layouts.find(l => l.id === modelData[0]).list.length; onTapped: Widgets.commit(Widgets.arrange(Widgets.layouts.find(l => l.id === modelData[0]).list)) } } } } } }
            Component { id: s4; Item { Column { anchors.centerIn: parent; spacing: 10; Head { a: qsTr("Glass and motion"); b: qsTr("Automatic is right for most computers") }
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 12; Repeater { model: [["auto", qsTr("Automatic"), qsTr("Chosen for this computer"), "auto_mode"], ["full", qsTr("Full Glass"), qsTr("Everything on"), "blur_on"], ["ultra", qsTr("Ultra Lite"), qsTr("For older computers"), "eco"]]; Opt { required property var modelData; icon: modelData[3]; label: modelData[1]; note: modelData[2]; on: Config.d.profile === modelData[0]; onTapped: Config.d.profile = modelData[0] } } }
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 12; topPadding: 4; Repeater { model: [[1, qsTr("Normal motion"), qsTr("Smooth and quick"), "animation"], [0.7, qsTr("Relaxed motion"), qsTr("Slower"), "slow_motion_video"], [0, qsTr("No motion"), qsTr("Nothing moves"), "motion_photos_off"]]; Opt { required property var modelData; icon: modelData[3]; label: modelData[1]; note: modelData[2]; on: Config.d.motion === modelData[0]; onTapped: Config.d.motion = modelData[0] } } } } } }
            Component { id: s5; Item { Column { anchors.centerIn: parent; spacing: 10; width: 560; Head { a: qsTr("Weather"); b: qsTr("Optional. Uses Open-Meteo, no account needed") }
                Field { width: parent.width; height: 46; icon: "search"; hint: qsTr("Your town"); text: Config.d.weatherPlace; onAccepted: t => Weather.find(t, r => shell.found = r) }
                Repeater { model: shell.found.slice(0, 4); Rectangle { required property var modelData; width: parent.width; height: 44; radius: 12; color: wt.hot ? Theme.hover : Theme.fill; T { anchors.left: parent.left; anchors.leftMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: modelData.name + ", " + (modelData.admin1 ? modelData.admin1 + ", " : "") + (modelData.country ?? ""); size: 14 } Tap { id: wt; anchors.fill: parent; onClicked: { Config.d.weatherLat = modelData.latitude; Config.d.weatherLon = modelData.longitude; Config.d.weatherPlace = modelData.name + (modelData.country_code ? ", " + modelData.country_code : ""); Config.d.weatherEnabled = true; shell.found = [] } } } }
                T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Config.d.weatherEnabled ? qsTr("Weather for ") + Config.d.weatherPlace : qsTr("Weather stays off"); size: 13; dim: true; height: 30 } } } }
            Component { id: s6; Item { Column { anchors.centerIn: parent; spacing: 10; width: 620; Head { a: qsTr("Optional applications"); b: qsTr("Nothing is needed. Software opens with your choice") }
                Grid { anchors.horizontalCenter: parent.horizontalCenter; columns: 2; spacing: 10; Repeater { model: [["libreoffice-fresh", qsTr("Office"), qsTr("Documents and spreadsheets"), "description"], ["gimp", qsTr("Photo editor"), "GIMP", "image"], ["vlc", "VLC", qsTr("Another media player"), "play_circle"], ["git", "Git", qsTr("Version control for projects"), "code"]]; Opt { required property var modelData; width: 300; height: 100; icon: modelData[3]; label: modelData[1]; note: modelData[2]; onTapped: Actions.app("software", modelData[0]) } } } } } }
            Row { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 42 } spacing: 8; Repeater { model: shell.last + 1; Rectangle { required property int index; width: shell.step === index ? 24 : 8; height: 8; radius: 4; color: shell.step === index ? Theme.accent : Theme.text2; opacity: shell.step === index ? 1 : 0.4; Behavior on width { NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } } } } }
            Btn { anchors { left: parent.left; bottom: parent.bottom; margins: 24 } size: 42; text: shell.step === 0 ? qsTr("Skip") : qsTr("Back"); onClicked: shell.step === 0 ? shell.finish() : shell.step-- }
            Btn { anchors { right: parent.right; bottom: parent.bottom; margins: 24 } size: 42; text: shell.step === shell.last ? qsTr("Start using Sputnik") : qsTr("Continue"); kind: "accent"; onClicked: shell.step === shell.last ? shell.finish() : shell.step++ }
        } }
    }
}
