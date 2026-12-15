import QtQuick
import Quickshell
import qs.common
import qs.ui

Popup {
    id: pop
    name: "notifications"
    pw: 420
    ph: Math.min((screen?.height ?? 1080) - 150, 660)
    anchors { top: true; right: !Lang.rtl; left: Lang.rtl }
    margins { top: 10; right: 12; left: 12 }
    onOpened: Notifs.readAll()
    content: Item {
        Row { anchors.left: parent.left; anchors.leftMargin: 22; y: 20; T { text: qsTr("Notifications"); size: 18; weight: 640 } }
        Row { anchors { right: parent.right; rightMargin: 16; top: parent.top; topMargin: 14 } spacing: 6
            Btn { size: 34; icon: Config.d.dnd ? "notifications_off" : "notifications"; checked: Config.d.dnd; kind: "fill"; onClicked: Config.d.dnd = !Config.d.dnd }
            Btn { size: 34; text: qsTr("Clear all"); kind: "fill"; enabled: Notifs.history.length > 0; onClicked: Notifs.clear() } }
        property var wide: ({})                // which groups are opened: { app: true }
        id: root
        ListView {
            id: lv
            anchors { fill: parent; topMargin: 62; margins: 14 }
            spacing: 12; clip: true; boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: Notifs.groups; objectProp: "app" }
            remove: Transition { ParallelAnimation { NumberAnimation { property: "opacity"; to: 0; duration: Motion.popupOut } NumberAnimation { property: "x"; to: 60; duration: Motion.popupOut } } }
            displaced: Transition { NumberAnimation { property: "y"; duration: Motion.widget; easing.type: Easing.OutCubic } }
            delegate: Column {
                id: g
                required property var modelData
                readonly property var list: modelData.list
                readonly property bool many: list.length > 1
                readonly property bool open: !many || !!root.wide[modelData.app]
                width: lv.width; spacing: 6
                Item { visible: g.many; width: parent.width; height: 30
                    Row { anchors.left: parent.left; anchors.leftMargin: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                        T { text: g.modelData.app; size: 13; weight: 620; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle { width: Math.max(20, gn.implicitWidth + 12); height: 20; radius: 10; color: Theme.alpha(Theme.accent, 0.6); anchors.verticalCenter: parent.verticalCenter; T { id: gn; anchors.centerIn: parent; text: g.list.length; size: 11.5; weight: 650; color: Theme.accentInk } } }
                    Row { anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4
                        Btn { size: 28; icon: g.open ? "expand_less" : "expand_more"; text: g.open ? qsTr("Less") : qsTr("All"); onClicked: { const m = Object.assign({}, root.wide); m[g.modelData.app] = !g.open; root.wide = m } }
                        Btn { size: 28; icon: "close"; round: true; tint: Theme.text2; onClicked: Notifs.clearApp(g.modelData.app) } } }
                Repeater {
                    model: ScriptModel { values: g.open ? g.list : g.list.slice(0, 1); objectProp: "key" }
                    NotifyCard { id: nc; required property var modelData; width: g.width; n: modelData; inCenter: true
                        NumberAnimation on opacity { from: 0; to: 1; duration: Motion.popupIn } }
                }
                // the edges of the cards below: there is more
                Item { visible: g.many && !g.open; width: parent.width; height: 9
                    Rectangle { x: 14; y: -8; width: parent.width - 28; height: 14; radius: 12; z: -1; color: Theme.fill; border.width: 1; border.color: Theme.alpha(Theme.line, 0.2) } }
            }
        }
        Column { visible: !Notifs.history.length; anchors.centerIn: parent; spacing: 10
            Icon { name: "notifications"; size: 48; color: Theme.text2; opacity: 0.6; anchors.horizontalCenter: parent.horizontalCenter }
            T { text: Config.d.dnd ? qsTr("Do Not Disturb is on") : qsTr("You're all caught up"); size: 15; dim: true; anchors.horizontalCenter: parent.horizontalCenter } }
    }
}
