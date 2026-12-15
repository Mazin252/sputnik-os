import QtQuick
import QtQuick.Shapes
import qs.common

// Progress ring with a centred label, as in the reference statistics widget.
Item {
    id: root
    property real value: 0
    property string label: ""
    property string sub: ""
    property real thick: 7
    property real shown: value
    // small changes jump: animating every 1 % step would redraw the whole desktop surface for a second each time
    Behavior on shown { enabled: Math.abs(root.value - root.shown) > 0.06; NumberAnimation { duration: Motion.slow; easing.type: Easing.OutCubic } }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: root.thick; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            strokeColor: Theme.dark ? Theme.alpha(Qt.color(Theme.base.border), 0.28) : Qt.rgba(0.1, 0.2, 0.4, 0.14)
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.thick) / 2; radiusY: radiusX; startAngle: 135; sweepAngle: 270 }
        }
        ShapePath {
            strokeWidth: root.thick; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            strokeColor: root.value > 0.9 ? Theme.error : Theme.dark ? Qt.lighter(Theme.accent, 1.35) : Theme.accent
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.thick) / 2; radiusY: radiusX; startAngle: 135; sweepAngle: Math.max(0.1, 270 * Math.min(1, root.shown)) }
        }
    }
    Column {
        anchors.centerIn: parent
        T { anchors.horizontalCenter: parent.horizontalCenter; text: root.label; size: root.width * (root.sub ? 0.185 : 0.215); weight: 640 }
        T { visible: root.sub !== ""; anchors.horizontalCenter: parent.horizontalCenter; text: root.sub; size: root.width * 0.115; dim: true }
    }
}
