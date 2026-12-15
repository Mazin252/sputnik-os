import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    property var host
    Component.onCompleted: Sys.users++
    Component.onDestruction: Sys.users--
    readonly property string mount: host ? host.cfg("mount", "/") : "/"
    readonly property var d: Sys.disks.find(x => x.mount === mount) ?? Sys.rootDisk
    function menuItems() { return Sys.disks.map(x => ({ text: x.mount, icon: "hard_drive", on: x.mount === mount, run: () => host.setCfg("mount", x.mount) })) }
    Image { id: ic; width: 54; height: 54; anchors.left: parent.left; anchors.leftMargin: 22; anchors.verticalCenter: parent.verticalCenter; source: Apps.iconFor("drive-harddisk"); sourceSize: Qt.size(108, 108) }
    Column {
        anchors { left: ic.right; leftMargin: 18; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
        spacing: 5
        T { text: root.d ? (root.d.mount === "/" ? (Sys.live ? qsTr("Live session (in memory)") : qsTr("System storage")) : root.d.mount) : qsTr("Storage"); size: 17; weight: 620 }
        T { text: root.d ? Sys.bytes(root.d.avail) + qsTr(" free of ") + Sys.bytes(root.d.size) : qsTr("Reading…"); size: 13; dim: true }
        Item { width: 1; height: 2 }
        Meter { width: parent.width; height: 9; value: root.d ? root.d.used / root.d.size : 0; tone: root.d && root.d.used / root.d.size > 0.9 ? Theme.error : Theme.accent }
    }
    Tap { anchors.fill: parent; onClicked: Apps.run(["thunar", root.mount]) }
}
