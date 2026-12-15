import QtQuick
import QtQuick.Shapes
import qs.common
// Filled line graph of 0..1 values, at most 60; the newest is at the right
Item {
    id: root
    property var values: []
    property color tone: Theme.accent
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 2; strokeColor: root.tone; fillColor: "transparent"
            PathPolyline { path: root.values.map((v, i) => Qt.point((60 - root.values.length + i) / 59 * root.width, root.height - 3 - Math.min(1, v) * (root.height - 8))) }
        }
        ShapePath {
            strokeWidth: 0; strokeColor: "transparent"
            fillGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: root.height; GradientStop { position: 0; color: Theme.alpha(root.tone, 0.45) } GradientStop { position: 1; color: Theme.alpha(root.tone, 0.02) } }
            PathPolyline { path: root.values.length < 2 ? [] : [Qt.point((60 - root.values.length) / 59 * root.width, root.height), ...root.values.map((v, i) => Qt.point((60 - root.values.length + i) / 59 * root.width, root.height - 3 - Math.min(1, v) * (root.height - 8))), Qt.point(root.width, root.height)] }
        }
    }
}
