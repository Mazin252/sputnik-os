import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common

// Base of every popup panel. The compositor animates it (popin + fade, see sputnik.lua); content unloads after closing.
PanelWindow {
    id: win
    required property string name
    property bool keep: false                  // keep the content loaded after closing (launchpad: opens instantly)
    property Component content
    property real pw: 380
    property real ph: 400
    property alias item: loader.item
    property string mon: ""                    // name of the monitor this instance belongs to
    readonly property bool shown: Panels.open === name && Panels.target === mon
    property bool typing: false
    visible: shown
    color: "transparent"
    implicitWidth: pw
    implicitHeight: ph
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "sputnik-popup"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    signal opened()
    onShownChanged: if (shown) { unload.stop(); opened() } else unload.restart()
    Timer { id: unload; interval: 320; onTriggered: if (!win.keep) loader.active = false }
    onOpened: { loader.active = true; loader.forceActiveFocus() }
    HyprlandFocusGrab { active: win.shown; windows: [win, ...Grab.friends]; onCleared: if (win.shown) Panels.close() }
    Glass { anchors.fill: parent; radius: Theme.radius + 6; strength: 1.35; own: Config.d.opPopup; strongLine: true }
    Loader {
        id: loader
        LayoutMirroring.enabled: Lang.rtl
        LayoutMirroring.childrenInherit: true
        anchors.fill: parent
        focus: true
        active: false
        sourceComponent: win.content
        Keys.onEscapePressed: Panels.close()
    }
}
