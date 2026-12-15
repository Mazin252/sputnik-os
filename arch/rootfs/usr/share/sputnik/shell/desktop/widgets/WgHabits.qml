import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    property var host
    function menuItems() { return [{ text: qsTr("Edit habits"), icon: "settings", run: () => Actions.app("settings", "widgets") }] }
    ListView {
        anchors { fill: parent; margins: 16 }
        model: Local.d.habits; spacing: 10; clip: true; interactive: contentHeight > height
        delegate: Item {
            required property var modelData
            readonly property int n: Local.habit(modelData.name)
            readonly property bool done: n >= modelData.goal
            width: ListView.view.width; height: 112
            Icon { id: hi; name: modelData.icon || "water_drop"; size: 34; color: done ? Theme.success : "#6db7ff"; y: 8; anchors.left: parent.left; anchors.leftMargin: 4 }
            Column { anchors { left: hi.right; leftMargin: 14; verticalCenter: hi.verticalCenter }
                T { text: modelData.name; size: 16; weight: 620 }
                T { text: n + qsTr(" of ") + modelData.goal + " " + (modelData.unit || "") + (done ? " · done" : qsTr(" today")); size: 12; dim: true } }
            Row { anchors { right: parent.right; verticalCenter: hi.verticalCenter } spacing: 6
                Btn { size: 34; icon: "remove"; kind: "fill"; enabled: n > 0; onClicked: Local.bump(modelData.name, -1) }
                Btn { size: 34; icon: "add"; kind: "accent"; onClicked: Local.bump(modelData.name, 1) } }
            Row { y: 66; width: parent.width; spacing: 5
                Repeater { model: Math.min(16, modelData.goal)
                    Rectangle { required property int index; width: (parent.width - 5 * (Math.min(16, modelData.goal) - 1)) / Math.min(16, modelData.goal); height: 26; radius: 8; color: index < n ? (done ? Theme.success : "#6db7ff") : Theme.fill; Behavior on color { ColorAnimation { duration: Motion.widget } } } } }
        }
    }
}
