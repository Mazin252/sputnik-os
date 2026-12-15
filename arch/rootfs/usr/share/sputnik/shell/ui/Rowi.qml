import QtQuick
import qs.common
// Settings row: label and note at the left, control at the right
Item {
    id: root
    property string label: ""
    property string note: ""
    default property alias kids: right.data
    width: parent?.width ?? 300
    height: Math.max(note ? 52 : 42, right.implicitHeight + 8)
    Column { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; width: parent.width - right.width - 20
        T { width: parent.width; text: root.label; size: 14; weight: 500 }
        T { width: parent.width; visible: root.note !== ""; text: root.note; size: 12; dim: true } }
    Row { id: right; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8 }
}
