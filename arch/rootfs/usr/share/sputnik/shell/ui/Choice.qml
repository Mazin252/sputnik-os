import QtQuick
import qs.common
// Segmented choice. options: [[value, label]]
Row {
    id: root
    property var options: []
    property var value
    signal picked(var v)
    spacing: 6
    Repeater { model: root.options; Btn { required property var modelData; text: modelData[1]; kind: "fill"; size: 32; checked: root.value === modelData[0]; onClicked: root.picked(modelData[0]) } }
}
