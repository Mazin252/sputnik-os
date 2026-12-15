import QtQuick
import Quickshell.Widgets
import qs.common

// Image clipped to rounded corners. Qt's software painter (no graphics processor) cannot run the clipping shader, so there the
// picture keeps square corners, a little inside the rounded frame.
Rectangle {
    id: root
    property string source: ""
    property int fillMode: Image.PreserveAspectCrop
    property int px: 0
    readonly property int status: pic.item ? pic.item.status : Image.Null
    readonly property bool painter: GraphicsInfo.api === GraphicsInfo.Software
    color: "transparent"
    radius: 14
    Component {
        id: soft
        Image { clip: true; source: root.source; fillMode: root.fillMode; asynchronous: true; sourceSize.width: root.px > 0 ? root.px : Math.max(64, Math.ceil(root.width * 1.1)) }
    }
    Component {
        id: round
        ClippingRectangle {
            readonly property int status: img.status
            color: "transparent"
            radius: root.radius
            Image { id: img; anchors.fill: parent; source: root.source; fillMode: root.fillMode; asynchronous: true; mipmap: true; sourceSize.width: root.px > 0 ? root.px : Math.max(64, Math.ceil(root.width * 1.25)) }
        }
    }
    Loader { id: pic; z: -1; anchors { fill: parent; margins: root.painter ? Math.min(6, root.radius * 0.3) : 0 } sourceComponent: root.painter ? soft : round }
}
