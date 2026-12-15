import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.ui

// Alt + Tab. The compositor keeps the list and does the switching (Sputnik.switch in sputnik.lua); this only draws it.
// It never takes the keyboard, and a quick Alt + Tab is over before it appears.
PanelWindow {
    id: win
    property string mon: ""
    readonly property bool wanted: Hypr.tabList.length > 1 && Hyprland.focusedMonitor?.name === mon
    property bool due: false
    onWantedChanged: if (wanted) wait.restart(); else { wait.stop(); due = false }
    Timer { id: wait; interval: 130; onTriggered: win.due = win.wanted }
    visible: wanted && due
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: Math.min(screen.width - 120, grid.implicitWidth + 36)
    implicitHeight: grid.implicitHeight + 36
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "sputnik-popup"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    readonly property var wins: wanted ? Hypr.tabList.map(a => Hypr.windows.find(t => Hypr.addr(t) === a)).filter(t => t) : []
    Glass { anchors.fill: parent; radius: Theme.radius + 8; strength: 1.4; own: Config.d.opPopup; strongLine: true }
    Grid {
        id: grid
        anchors.centerIn: parent
        columns: Math.max(1, Math.min(win.wins.length, Math.floor((win.screen.width - 200) / 236))); spacing: 10
        Repeater {
            model: win.wins
            Rectangle {
                id: c
                required property var modelData
                required property int index
                readonly property bool on: Hypr.tabAt === index + 1
                readonly property string appIcon: Apps.forClass(Hypr.cls(modelData))?.icon ?? ""
                width: 226; height: 178; radius: 15
                color: on ? Theme.alpha(Theme.accent, 0.36) : tp.hot ? Theme.hover : "transparent"
                border.width: on ? 2 : 0; border.color: Theme.accent
                Row { x: 11; y: 10; spacing: 8; AppIcon { size: 22; name: c.appIcon; anchors.verticalCenter: parent.verticalCenter }
                    T { width: 172; text: c.modelData.title || Hypr.cls(c.modelData); size: 12.5; weight: 560; anchors.verticalCenter: parent.verticalCenter } }
                Rectangle { x: 10; y: 40; width: 206; height: 128; radius: 10; color: Theme.alpha(Theme.background, 0.5); clip: true
                    ScreencopyView { id: cap; anchors.centerIn: parent; captureSource: win.due && !Hypr.isHidden(c.modelData) ? c.modelData.wayland : null; live: false; constraintSize: Qt.size(204, 126) }
                    AppIcon { visible: !cap.hasContent; anchors.centerIn: parent; size: 54; name: c.appIcon; opacity: Hypr.isHidden(c.modelData) ? 0.7 : 1 } }
                Tap { id: tp; anchors.fill: parent; onClicked: Hypr.lua("Sputnik.switch_to(" + (c.index + 1) + ")") }
            }
        }
    }
}
