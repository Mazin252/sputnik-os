import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common

// Where a dragged window will land when it is let go at the edge of the screen.
PanelWindow {
    id: win
    property string mon: ""
    readonly property var zone: Hypr.snapZone && Hypr.snapZone.mon === mon ? Hypr.snapZone : null
    property var last: ({ x: 0, y: 0, w: 10, h: 10 })
    onZoneChanged: if (zone) last = zone
    visible: zone !== null || box.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}                                   // the pointer goes straight through
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "sputnik-snap"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    component Ease: NumberAnimation { duration: Motion.popupIn; easing.type: Easing.OutCubic }
    Rectangle {
        id: box
        readonly property bool glide: opacity > 0.3
        x: win.last.x; y: win.last.y; width: win.last.w; height: win.last.h
        radius: Theme.radius; color: Theme.alpha(Theme.accent, 0.20); border.width: 2; border.color: Theme.alpha(Theme.accent, 0.85)
        opacity: win.zone ? 1 : 0; scale: win.zone ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: Motion.hover } }
        Behavior on scale { Ease {} }
        Behavior on x { enabled: box.glide; Ease {} }
        Behavior on y { enabled: box.glide; Ease {} }
        Behavior on width { enabled: box.glide; Ease {} }
        Behavior on height { enabled: box.glide; Ease {} }
    }
}
