import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.ui

// Notification banners.
PanelWindow {
    id: win
    readonly property bool left: Config.d.notifyCorner.endsWith("left")
    readonly property bool low: Config.d.notifyCorner.startsWith("bottom")
    anchors { top: !low; bottom: low; right: !left; left: left }
    margins { top: 10; bottom: 10; right: 12; left: 12 }
    visible: Notifs.toasts.length > 0 || linger.running
    onVisibleChanged: {}
    exclusiveZone: 0
    color: "transparent"
    implicitWidth: 404
    implicitHeight: Math.max(1, lv.contentHeight)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "sputnik-notify"
    Connections { target: Notifs; function onToastsChanged() { linger.restart() } }
    Timer { id: linger; interval: 500 }
    mask: Region { item: lv.contentItem }
    ListView {
        id: lv
        anchors.fill: parent
        spacing: 10; interactive: false
        verticalLayoutDirection: win.low ? ListView.BottomToTop : ListView.TopToBottom
        model: ScriptModel { values: Notifs.toasts; objectProp: "key" }
        add: Transition { ParallelAnimation { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.notify } NumberAnimation { property: "x"; from: win.left ? -70 : 70; to: 0; duration: Motion.notify * 1.3; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: Motion.notify; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } } }
        remove: Transition { ParallelAnimation { NumberAnimation { property: "opacity"; to: 0; duration: Motion.popupOut } NumberAnimation { property: "x"; to: win.left ? -60 : 60; duration: Motion.popupOut; easing.type: Easing.InCubic } } }
        displaced: Transition { NumberAnimation { property: "y"; duration: Motion.widget; easing.type: Easing.OutCubic } }
        delegate: Item {
            id: d
            required property var modelData
            width: lv.width; height: card.height
            HoverHandler { id: hv }
            Glass { anchors.fill: parent; radius: 18; strength: 1.5; own: Config.d.opPopup; strongLine: true }
            NotifyCard { id: card; width: parent.width; n: d.modelData }
            Timer { running: !hv.hovered && !d.modelData.urgent; interval: 6000; onTriggered: Notifs.hide(d.modelData) }
        }
    }
}
