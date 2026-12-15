import QtQuick
import qs.common

// Slider in the reference style: accent track, white knob.
Item {
    id: root
    property real value: 0             // 0..1
    property real from: 0
    property real to: 1
    readonly property real pos: Math.max(0, Math.min(1, (value - from) / (to - from)))
    property bool live: true
    property real thick: 6
    signal moved(real v)
    signal done(real v)
    implicitHeight: 22
    implicitWidth: 160
    opacity: enabled ? 1 : 0.4
    property real drag: -1
    readonly property real shownPos: drag >= 0 ? drag : pos
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: root.thick; radius: height / 2
        color: Theme.dark ? Qt.rgba(1, 1, 1, 0.17) : Qt.rgba(0.1, 0.2, 0.4, 0.18)
        Rectangle { width: Math.max(height, knob.x + knob.width / 2); height: parent.height; radius: height / 2; color: Theme.accent }
    }
    Rectangle {
        id: knob
        width: 17; height: 17; radius: 9; color: "#ffffff"
        x: root.shownPos * (root.width - width)
        anchors.verticalCenter: parent.verticalCenter
        scale: ma.pressed ? 1.18 : ma.containsMouse ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: Motion.hover; easing.type: Easing.OutCubic } }
        Behavior on x { enabled: root.drag < 0; NumberAnimation { duration: Motion.hover; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent; anchors.margins: -4
        hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor
        function at(x) { return Math.max(0, Math.min(1, (x - 4 - knob.width / 2) / (root.width - knob.width))) }
        function val(p) { return root.from + p * (root.to - root.from) }
        onPressed: m => { root.drag = at(m.x); if (root.live) root.moved(val(root.drag)) }
        onPositionChanged: m => { if (pressed) { root.drag = at(m.x); if (root.live) root.moved(val(root.drag)) } }
        onReleased: { root.moved(val(root.drag)); root.done(val(root.drag)); Qt.callLater(() => root.drag = -1) }
        onWheel: w => { const v = Math.max(root.from, Math.min(root.to, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05) * (root.to - root.from))); root.moved(v); root.done(v) }
    }
}
