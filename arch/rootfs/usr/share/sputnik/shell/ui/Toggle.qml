import QtQuick
import qs.common

Rectangle {
    id: root
    property bool on: false
    signal toggled(bool v)
    implicitWidth: 42; implicitHeight: 24; radius: 12
    opacity: enabled ? 1 : 0.4
    color: on ? Theme.accent : Theme.dark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0.1, 0.2, 0.4, 0.2)
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0; border.color: Theme.text
    Keys.onSpacePressed: toggled(!on)
    Behavior on color { ColorAnimation { duration: Motion.hover } }
    Rectangle {
        width: 18; height: 18; radius: 9; color: "#fff"; y: 3
        x: root.on !== Lang.rtl ? root.width - width - 3 : 3
        Behavior on x { NumberAnimation { duration: Motion.hover * 1.6; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }
    }
    Tap { anchors.fill: parent; onClicked: root.toggled(!root.on) }
}
