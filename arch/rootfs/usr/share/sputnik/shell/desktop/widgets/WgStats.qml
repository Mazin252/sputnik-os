import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    property var host
    Component.onCompleted: Sys.users++
    Component.onDestruction: Sys.users--
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 20
        spacing: (root.width - 40 - 3 * 110) / 2
        component Stat: Column {
            property alias value: ring.value; property alias label: ring.label; property alias sub: ring.sub; property string name; property string icon
            spacing: 4
            Ring { id: ring; width: 110; height: 110; thick: 8 }
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 7
                Icon { name: icon; size: 18; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                T { text: name; size: 14; weight: 540; height: 20; anchors.verticalCenter: parent.verticalCenter } }
        }
        Stat { name: "CPU"; icon: "memory"; value: Sys.cpu; label: Math.round(Sys.cpu * 100) + "%" }
        Stat { name: "RAM"; icon: "memory_alt"; value: Sys.mem; label: (Sys.memUsed / 1048576).toFixed(1) + qsTr(" GB"); sub: "/ " + (Sys.memTotal / 1048576).toFixed(1) + qsTr(" GB") }
        Stat { name: qsTr("Disk"); icon: "hard_drive"; value: Sys.rootDisk ? Sys.rootDisk.used / Sys.rootDisk.size : 0; label: Sys.rootDisk ? Math.round(Sys.rootDisk.used / Sys.rootDisk.size * 100) + "%" : "–" }
    }
    T { visible: root.height > 205; anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter } text: "↓ " + Sys.bytes(Sys.down) + "/s    ↑ " + Sys.bytes(Sys.up) + "/s"; size: 12; dim: true }
    Tap { anchors.fill: parent; onClicked: Actions.app("mission", "performance") }
}
