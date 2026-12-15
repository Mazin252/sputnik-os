import QtQuick
import qs.common
// Slider with its value
Row {
    id: root
    property alias value: s.value; property alias from: s.from; property alias to: s.to
    property string unit: ""; property int digits: 0; property real factor: 1
    signal moved(real v)
    spacing: 12
    Slide { id: s; width: 220; anchors.verticalCenter: parent.verticalCenter; onMoved: v => root.moved(v) }
    T { width: 56; text: (s.value * root.factor).toFixed(root.digits) + root.unit; size: 13; dim: true; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
}
