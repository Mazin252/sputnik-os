import QtQuick
import qs.common

// Progress bar.
Rectangle {
    property real value: 0
    property color tone: Theme.accent
    implicitHeight: 6; radius: height / 2
    color: Theme.dark ? Qt.rgba(1, 1, 1, 0.15) : Qt.rgba(0.1, 0.2, 0.4, 0.15)
    Rectangle {
        anchors.left: parent.left
        height: parent.height; radius: height / 2; color: parent.tone
        width: Math.max(parent.value > 0 ? height : 0, Math.min(1, parent.value) * parent.width)
        Behavior on width { NumberAnimation { duration: Motion.slow; easing.type: Easing.OutCubic } }
    }
}
