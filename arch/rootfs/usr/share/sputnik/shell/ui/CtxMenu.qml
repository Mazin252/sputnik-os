import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common

// The one context menu. Panels.context = { x, y, up, items: [{ text, icon, run, danger, sep, on }] }
PanelWindow {
    id: win
    readonly property var ctx: Panels.context
    readonly property bool shown: ctx !== null && ctx.screen === screen.name
    visible: shown
    color: "transparent"
    anchors { left: true; top: true }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 232
    implicitHeight: col.implicitHeight + 14
    margins.left: ctx ? Math.max(8, Math.min(ctx.x, screen.width - implicitWidth - 8)) : 0
    margins.top: ctx ? Math.max(8, Math.min(ctx.up ? ctx.y - implicitHeight : ctx.y, screen.height - implicitHeight - 8)) : 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "sputnik-popup"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    HyprlandFocusGrab { active: win.shown; windows: [win]; onCleared: Panels.context = null }
    Glass { anchors.fill: parent; radius: 15; strength: 1.5; own: Config.d.opPopup; strongLine: true }
    Column {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 7 }
        focus: true
        Keys.onEscapePressed: Panels.context = null
        Repeater {
            model: win.ctx?.items ?? []
            Item {
                required property var modelData
                width: col.width; height: modelData.sep ? 9 : 34
                Rectangle { visible: !!modelData.sep; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.line }
                Rectangle {
                    visible: !modelData.sep
                    anchors.fill: parent; radius: 9
                    color: mt.hot ? (modelData.danger ? Theme.alpha(Theme.error, 0.85) : Theme.hover) : "transparent"
                    Icon { id: ci; name: modelData.icon ?? ""; size: 17; anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; color: mt.hot && modelData.danger ? "#fff" : Theme.text2 }
                    T { anchors.left: parent.left; anchors.leftMargin: 36; width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; text: modelData.text ?? ""; size: 13; color: mt.hot && modelData.danger ? "#fff" : Theme.text }
                    Icon { visible: !!modelData.on; name: "check"; size: 16; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } }
                    Tap { id: mt; anchors.fill: parent; onClicked: { const r = modelData.run; Panels.context = null; if (r) r() } }
                }
            }
        }
    }
}
