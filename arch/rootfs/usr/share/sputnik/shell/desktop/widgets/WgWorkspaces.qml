import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    Row { anchors.left: parent.left; anchors.leftMargin: 18; y: 12; spacing: 9; Icon { name: "workspaces"; size: 18; anchors.verticalCenter: parent.verticalCenter } T { text: qsTr("Workspaces"); size: 15; weight: 620 } }
    Row {
        id: r
        anchors { fill: parent; margins: 16; topMargin: 44 }
        spacing: 10
        Repeater {
            model: Hypr.wsCount
            Rectangle {
                required property int index
                readonly property int ws: index + 1
                readonly property var wins: Hypr.windows.filter(t => t.workspace?.id === ws)
                width: (r.width - 10 * (Hypr.wsCount - 1)) / Hypr.wsCount; height: r.height; radius: 12
                color: Hypr.workspace === ws ? Theme.alpha(Theme.accent, 0.35) : wt.hot ? Theme.hover : Theme.fill
                border.width: Hypr.workspace === ws ? 1.5 : 0; border.color: Theme.accent
                Behavior on color { ColorAnimation { duration: Motion.widget } }
                T { anchors.left: parent.left; anchors.leftMargin: 10; y: 7; text: Hypr.wsName(ws); size: 13; weight: 620 }
                Flow { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 9 } spacing: 4
                    Repeater { model: wins.slice(0, 4); AppIcon { required property var modelData; size: 22; name: Apps.forClass(Hypr.cls(modelData))?.icon ?? Hypr.cls(modelData) } } }
                Tap { id: wt; anchors.fill: parent; onClicked: Hypr.go(ws) }
            }
        }
    }
}
