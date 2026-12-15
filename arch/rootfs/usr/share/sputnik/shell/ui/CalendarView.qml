import QtQuick
import qs.common
import qs.ui

Column {
    id: root
    property int offset: 0
    property real cell: width / 7
    property real rowH: 33
    readonly property date first: new Date(Time.now.getFullYear(), Time.now.getMonth() + offset, 1)
    readonly property int lead: (first.getDay() + 6) % 7
    spacing: 4
    Item {
        width: parent.width; height: 34
        T { anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter } text: Time.fmt(root.first, "MMMM yyyy"); size: 15; weight: 620 }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            Btn { size: 28; icon: "today"; visible: root.offset !== 0; onClicked: root.offset = 0 }
            Btn { size: 28; icon: "chevron_left"; onClicked: root.offset-- }
            Btn { size: 28; icon: "chevron_right"; onClicked: root.offset++ }
        }
    }
    Row { Repeater { model: [qsTr("Mon"), qsTr("Tue"), qsTr("Wed"), qsTr("Thu"), qsTr("Fri"), qsTr("Sat"), qsTr("Sun")]; T { required property var modelData; width: root.cell; height: 22; text: modelData; size: 11; dim: true; horizontalAlignment: Text.AlignHCenter } } }
    Grid {
        columns: 7
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), 1 - root.lead + index)
                readonly property bool here: day.getMonth() === root.first.getMonth()
                readonly property bool today: day.toDateString() === Time.now.toDateString()
                width: root.cell; height: root.rowH
                Rectangle { visible: parent.today; anchors.centerIn: parent; width: Math.min(parent.height, parent.width) - 3; height: width; radius: 9; color: Theme.accent }
                T { anchors.centerIn: parent; text: parent.day.getDate(); size: 13; weight: parent.today ? 700 : 480; color: parent.today ? Theme.accentInk : Theme.text; opacity: parent.here ? 1 : 0.32 }
            }
        }
    }
    MouseArea { z: -1; width: parent.width; height: 1; acceptedButtons: Qt.NoButton }
    WheelHandler { onWheel: e => root.offset += e.angleDelta.y > 0 ? -1 : 1 }
}
