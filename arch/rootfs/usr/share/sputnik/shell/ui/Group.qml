import QtQuick
import qs.common
// Card with rows
Card {
    id: root
    property string title: ""
    property string note: ""
    default property alias kids: col.data
    width: parent?.width ?? 400
    height: col.implicitHeight + (title ? 48 : 14) + 10
    T { visible: root.title !== ""; anchors.left: parent.left; anchors.leftMargin: 18; y: 13; text: root.title; size: 14; weight: 620 }
    T { visible: root.note !== ""; anchors { right: parent.right; rightMargin: 18 } y: 14; text: root.note; size: 12; dim: true; width: Math.min(implicitWidth, root.width * 0.6) }
    Column { id: col; anchors.left: parent.left; anchors.leftMargin: 18; y: root.title ? 44 : 12; width: parent.width - 36; spacing: 4 }
}
