import QtQuick
import qs.common

// Flickable with a slim overlay scrollbar. Put content in a Column of width `parent.width`.
Flickable {
    id: root
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    contentHeight: contentItem.childrenRect.height
    maximumFlickVelocity: 3200
    Rectangle {
        parent: root
        visible: root.contentHeight > root.height + 1
        x: root.width - 5; width: 4; radius: 2
        y: root.visibleArea.yPosition * root.height
        height: Math.max(24, root.visibleArea.heightRatio * root.height)
        color: Theme.text2
        opacity: root.moving ? 0.7 : 0.28
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }
    MouseArea { z: -1; anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: w => { root.contentY = Math.max(0, Math.min(Math.max(0, root.contentHeight - root.height), root.contentY - w.angleDelta.y * 0.6)) } }
}
