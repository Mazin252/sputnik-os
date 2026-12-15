import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    readonly property var list: Local.d.tasks
    Row { anchors.left: parent.left; anchors.leftMargin: 18; y: 14; spacing: 9; Icon { name: "list"; size: 20; anchors.verticalCenter: parent.verticalCenter } T { text: qsTr("Tasks"); size: 16; weight: 620 } }
    T { anchors { right: parent.right; rightMargin: 18 } y: 16; text: root.list.length ? root.list.filter(t => t.done).length + " / " + root.list.length : ""; size: 12; dim: true }
    ListView {
        id: lv
        anchors { fill: parent; topMargin: 46; leftMargin: 10; rightMargin: 10; bottomMargin: 54 }
        clip: true; model: root.list; boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            required property var modelData
            required property int index
            width: lv.width; height: 34; radius: 9; color: hov.hovered ? Theme.hover : "transparent"
            HoverHandler { id: hov }
            Rectangle {
                anchors.left: parent.left; anchors.leftMargin: 9; anchors.verticalCenter: parent.verticalCenter; width: 19; height: 19; radius: 5
                color: modelData.done ? Theme.accent : "transparent"; border.width: modelData.done ? 0 : 1.6; border.color: Theme.text2
                Icon { anchors.centerIn: parent; visible: modelData.done; name: "check"; size: 14; color: Theme.accentInk }
            }
            T { anchors { left: parent.left; leftMargin: 40; right: del.left; verticalCenter: parent.verticalCenter } text: modelData.t; size: 14; opacity: modelData.done ? 0.55 : 1; font.strikeout: modelData.done }
            Tap { anchors.fill: parent; onClicked: Local.toggleTask(index) }
            Btn { id: del; visible: hov.hovered; anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 2 } size: 26; icon: "close"; tint: Theme.text2; onClicked: Local.delTask(index) }
        }
    }
    T { visible: !root.list.length; anchors.centerIn: lv; text: qsTr("No tasks yet"); size: 13; dim: true }
    Field { id: f; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 } height: 36; icon: "add"; hint: qsTr("Add a task"); onAccepted: t => { Local.addTask(t); f.text = "" } }
}
