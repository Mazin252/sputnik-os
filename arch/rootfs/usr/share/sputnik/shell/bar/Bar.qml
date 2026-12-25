import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import qs.common
import qs.ui

// Top status bar.
PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Config.d.barHeight
    // behind a maximised window only a thin line at the edge is left; the pointer resting there brings the bar back
    readonly property bool filled: Hypr.filled(screen.name)
    property bool called: false
    readonly property bool away: filled && !called && Panels.open === "" && !Panels.context
    exclusiveZone: filled ? 0 : Config.d.barHeight
    margins.top: away ? 2 - Config.d.barHeight : 0
    Behavior on margins.top { NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
    onFilledChanged: called = false
    HoverHandler { id: touch; onHoveredChanged: { rest.stop(); gone.stop(); if (hovered) rest.start(); else gone.start() } }
    Timer { id: rest; interval: 160; onTriggered: bar.called = bar.filled }
    Timer { id: gone; interval: 450; onTriggered: bar.called = false }
    LazyLoader {
        active: bar.away && Hypr.filledPlain(bar.screen.name) !== null
        PanelWindow {
            readonly property var win: Hypr.filledPlain(bar.screen.name)
            screen: bar.screen
            anchors { top: true; right: !Lang.rtl; left: Lang.rtl }
            margins { top: 5; right: 8; left: 8 }
            implicitWidth: 90; implicitHeight: 28
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "sputnik-bar"
            HoverHandler { id: over }
            Rectangle { anchors.fill: parent; radius: 14; color: Theme.alpha(Theme.elevated, over.hovered ? 0.95 : 0.5); border.width: 1; border.color: Theme.alpha(Theme.line, 0.3)
                Row { anchors.centerIn: parent; spacing: 3; LayoutMirroring.enabled: Lang.rtl
                    Btn { size: 24; iconSize: 14; icon: "remove"; round: true; onClicked: Hypr.minimize(win) }
                    Btn { size: 24; iconSize: 12; icon: "filter_none"; round: true; onClicked: Hypr.maximize(win) }
                    Btn { size: 24; iconSize: 14; icon: "close"; round: true; kind: "danger"; onClicked: Hypr.close(win) } } }
        }
    }
    color: "transparent"
    // above the launchpad, like the rest of the time above the windows
    WlrLayershell.layer: Panels.open === "launchpad" ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "sputnik-bar"
    Component.onCompleted: { Grab.add(bar); if (Config.d.barStats) Sys.users++ }
    Component.onDestruction: Grab.remove(bar)
    Rectangle {
        anchors.fill: parent; visible: !bar.away || bar.margins.top > 3 - Config.d.barHeight
        color: Theme.alpha(Theme.background, Theme.solid ? 0.94 : Math.max(0.12, Math.min(1, 0.52 * Config.d.opBar)))
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.alpha(Theme.line, 0.16) }
    }
    component Pill: Rectangle {
        id: p
        property string panel: ""
        property bool open: panel !== "" && Panels.open === panel
        property int pad: 10
        default property alias data: pr.data
        signal tapped()
        signal scrolled(real d)
        signal alt()
        height: 28; radius: 14
        width: pr.implicitWidth + pad * 2
        anchors.verticalCenter: parent?.verticalCenter
        color: open ? Theme.alpha(Theme.accent, 0.55) : pt.pressed ? Theme.press : pt.hot ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.hover } }
        Row { id: pr; anchors.centerIn: parent; spacing: 9 }
        Tap { id: pt; z: -1; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: m => m.button === Qt.RightButton ? p.alt() : p.panel ? Panels.toggle(p.panel, bar.screen) : p.tapped()
            onWheel: w => p.scrolled(w.angleDelta.y > 0 ? 1 : -1) }
    }
    // start ----------------------------------------------------------------
    Row {
        id: startRow
        // room for the window title: up to the clock in the middle, less everything else on this side
        readonly property real titleRoom: { let w = 12 + 83 + 16; for (const c of children) if (c !== winRow && c.visible && c.width > 0) w += c.width + spacing; return (bar.width - centreRow.width) / 2 - w }
        LayoutMirroring.enabled: Lang.rtl
        LayoutMirroring.childrenInherit: true
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 6
        Pill {
            panel: "launchpad"
            Star { dim: 19; anchors.verticalCenter: parent.verticalCenter }
            T { text: "Sputnik OS"; weight: 620; size: 14; anchors.verticalCenter: parent.verticalCenter }
        }
        Pill { panel: "search"; pad: 7; Icon { name: "search"; size: 18 } }
        Pill { panel: "overview"; pad: 7; visible: Config.d.barWorkspaces; Icon { name: "grid_view"; size: 18 } }
        T { visible: Config.d.barWorkspaces && bar.width > 1500; text: qsTr("Workspaces"); size: 13; dim: true; anchors.verticalCenter: parent.verticalCenter }
        Rectangle {
            visible: Config.d.barWorkspaces
            anchors.verticalCenter: parent.verticalCenter
            width: wr.implicitWidth + 6; height: 28; radius: 9; color: Theme.fill; border.width: 1; border.color: Theme.alpha(Theme.line, 0.2)
            Row {
                id: wr
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: Hypr.wsCount
                    Rectangle {
                        required property int index
                        readonly property int ws: index + 1
                        readonly property bool cur: Hypr.workspace === ws
                        readonly property bool busy: Hypr.windows.some(t => t.workspace?.id === ws)
                        width: Math.max(30, wt.implicitWidth + 14); height: 22; radius: 7
                        color: cur ? Theme.accent : wm.hot ? Theme.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: Motion.widget } }
                        T { id: wt; anchors.centerIn: parent; text: Hypr.wsName(ws); size: 13; weight: cur ? 700 : busy ? 600 : 450; color: cur ? Theme.accentInk : Theme.text; opacity: cur || busy ? 1 : 0.65 }
                        Rectangle { visible: busy && !cur; width: 3; height: 3; radius: 2; color: Theme.brand; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 } }
                        Tap { id: wm; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => m.button === Qt.RightButton ? Panels.toggle("overview", bar.screen) : Hypr.go(ws)
                            onWheel: w => Hypr.go(Math.max(1, Hypr.workspace + (w.angleDelta.y > 0 ? -1 : 1))) }
                    }
                }
            }
        }
        // window controls for the focused window: the universal fallback for programs without their own title bar
        Row {
            id: winRow
            visible: Config.d.barTitle && Hypr.active !== null && !Hypr.isHidden(Hypr.active ?? ({})) && Hypr.inWorkspace > 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            leftPadding: 8
            Btn { size: 24; iconSize: 13; icon: "close"; round: true; kind: "danger"; tint: hot ? "#fff" : Theme.text2; onClicked: Hypr.close(Hypr.active) }
            Btn { size: 24; iconSize: 13; icon: "remove"; round: true; tint: Theme.text2; onClicked: Hypr.minimize(Hypr.active) }
            Btn { size: 24; iconSize: 11; icon: "crop_square"; round: true; tint: Theme.text2; onClicked: Hypr.maximize(Hypr.active); onSecondary: Panels.toggle("snaplayouts", bar.screen) }
            Btn { size: 24; iconSize: 13; icon: "open_in_full"; round: true; tint: Theme.text2; onClicked: Hypr.fullscreen(Hypr.active) }
            T { leftPadding: 8; rightPadding: 8; anchors.verticalCenter: parent.verticalCenter; text: Hypr.active?.title ?? ""; size: 12; dim: true; visible: startRow.titleRoom > 50; width: Math.min(implicitWidth, bar.width * 0.13, startRow.titleRoom) }
        }
    }
    // centre ---------------------------------------------------------------
    Row {
        id: centreRow
        LayoutMirroring.enabled: Lang.rtl
        LayoutMirroring.childrenInherit: true
        anchors.centerIn: parent
        spacing: 2
        Pill {
            panel: "calendar"
            T { visible: Config.d.barDate !== ""; text: Time.fmt(Time.now, Config.d.barDate || "d"); weight: 560; size: 14; anchors.verticalCenter: parent.verticalCenter }
            T { text: Time.hm; weight: 640; size: 14; anchors.verticalCenter: parent.verticalCenter }
        }
        Pill {
            visible: Config.d.barWeather && Weather.info !== null
            panel: "calendar"
            Icon { name: Weather.icon; size: 17 }
            T { text: Weather.info ? Weather.temp(Weather.info.t) : ""; size: 13; weight: 560 }
        }
        Pill {
            visible: Media.playing
            panel: "quicksettings"
            Icon { name: "music_note"; size: 16; color: Theme.accent }
            T { text: Media.title; size: 12; width: Math.min(implicitWidth, 150) }
        }
        Pill { visible: Config.d.scene !== ""; onTapped: Scenes.leave()
            Icon { name: Scenes.all.find(s => s.id === Config.d.scene)?.icon ?? "bookmark"; size: 15; color: Theme.accent }
            T { text: Scenes.all.find(s => s.id === Config.d.scene)?.name ?? ""; size: 12 } }
    }
    // end ------------------------------------------------------------------
    Row {
        LayoutMirroring.enabled: Lang.rtl
        LayoutMirroring.childrenInherit: true
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 2
        Pill {
            visible: Actions.recording
            onTapped: Actions.record()
            Rectangle { width: 9; height: 9; radius: 5; color: Theme.error; anchors.verticalCenter: parent.verticalCenter }
            T { text: qsTr("Stop recording"); size: 12 }
        }
        Pill { visible: Perf.safeBoot; onTapped: Actions.app("settings", "optimization"); Icon { name: "shield"; size: 16; color: Theme.warning } T { text: qsTr("Safe graphics"); size: 12 } }
        Row {
            visible: Config.d.barTray
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
                model: SystemTray.items
                Item {
                    required property var modelData
                    width: 26; height: 26
                    Image { anchors.centerIn: parent; width: 17; height: 17; source: modelData.icon; sourceSize: Qt.size(34, 34) }
                    Tap { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: m => { const p = mapToItem(null, m.x, 34); if (m.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate(); else if (modelData.hasMenu) modelData.display(bar, p.x, p.y) } }
                }
            }
        }
        Pill {
            visible: Config.d.barStats
            onTapped: Actions.app("mission")
            Icon { name: "memory"; size: 16 } T { text: Math.round(Sys.cpu * 100) + "%"; size: 12 }
            Icon { name: "memory_alt"; size: 16 } T { text: Math.round(Sys.mem * 100) + "%"; size: 12 }
        }
        Pill { visible: Local.d.shelf.length > 0 || Panels.open === "shelf"; panel: "shelf"; Icon { name: "inventory_2"; size: 17 } T { text: Local.d.shelf.length; size: 12 } }
        // keyboard layout, shown only when there is more than one (Alt + Shift switches)
        Pill { visible: Config.d.kbLayout.includes(","); pad: 9; onTapped: Actions.app("settings", "language")
            Icon { name: "keyboard"; size: 16; anchors.verticalCenter: parent.verticalCenter }
            T { text: Hypr.kbArabic ? "ع" : "EN"; size: 12.5; weight: 650; anchors.verticalCenter: parent.verticalCenter } }
        // language: a click switches the whole interface
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: lr.implicitWidth + 24; height: 28; radius: 14
            color: lt.hot ? Theme.hover : Theme.fill; border.width: 1; border.color: Theme.alpha(Theme.line, 0.28)
            Row { id: lr; anchors.centerIn: parent; spacing: 8
                Icon { name: "language"; size: 16; anchors.verticalCenter: parent.verticalCenter }
                T { text: "EN"; size: 12.5; weight: Lang.rtl ? 430 : 680; opacity: Lang.rtl ? 0.65 : 1; anchors.verticalCenter: parent.verticalCenter }
                Rectangle { width: 1; height: 14; color: Theme.text2; opacity: 0.6; anchors.verticalCenter: parent.verticalCenter }
                T { text: "العربية"; size: 12.5; weight: Lang.rtl ? 680 : 430; opacity: Lang.rtl ? 1 : 0.75; anchors.verticalCenter: parent.verticalCenter } }
            Tap { id: lt; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => m.button === Qt.RightButton ? Actions.app("settings", "language") : Lang.toggle() }
        }
        Item { width: 4; height: 1 }
        Pill { panel: "quicksettings"; pad: 7; Icon { name: Net.icon; size: 18 } }
        Pill { panel: "quicksettings"; pad: 7; visible: Net.hasBt; Icon { name: !Net.btOn ? "bluetooth_disabled" : Net.btConnected.length ? "bluetooth_connected" : "bluetooth"; size: 17; opacity: Net.btOn ? 1 : 0.5 } }
        Pill { panel: "quicksettings"; pad: 7; onScrolled: d => Audio.setVolume(Audio.volume + d * 0.05); onAlt: Audio.toggleMute()
            Icon { name: Audio.icon; size: 19; opacity: Audio.hasSink ? 1 : 0.45 } }
        Pill { panel: "quicksettings"; pad: 7; visible: Net.hasBattery
            Icon { name: Net.batteryIcon; size: 18; color: Net.charge < 0.15 && !Net.charging ? Theme.error : Theme.text }
            T { visible: Config.d.barBattery; text: Math.round(Net.charge * 100) + "%"; size: 12; weight: 560 } }
        Pill { panel: "notifications"; pad: 7
            Item { width: 18; height: 18; Icon { name: Config.d.dnd ? "notifications_off" : "notifications"; size: 18 }
                Rectangle { visible: Notifs.unread > 0; width: 7; height: 7; radius: 4; color: Theme.brand; anchors { right: parent.right; top: parent.top } } } }
        Pill { panel: "power"; pad: 7; Icon { name: "power_settings_new"; size: 18 } }
    }
}
