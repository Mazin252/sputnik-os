import QtQuick
import qs.common
import qs.ui

// Graphics processor. Shows what the driver reports, and says so when it reports nothing
Item {
    id: root
    property var host
    Component.onCompleted: { Sys.users++; Sys.gpuUsers++ }
    Component.onDestruction: { Sys.users--; Sys.gpuUsers-- }
    Graph { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1; bottomMargin: 12 } height: parent.height * 0.42; values: Sys.gpuHist; opacity: 0.55; tone: Theme.dark ? Qt.lighter(Theme.accent, 1.2) : Theme.accent }
    Row { anchors.left: parent.left; anchors.leftMargin: 18; y: 15; spacing: 8; Icon { name: "developer_board"; size: 18; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter } T { text: qsTr("Graphics"); size: 13; weight: 560; dim: true; anchors.verticalCenter: parent.verticalCenter } }
    T { anchors.left: parent.left; anchors.leftMargin: 18; y: 42; width: parent.width - 30; text: Sys.gpuBusy >= 0 ? Math.round(Sys.gpuBusy * 100) + "%" : "–"; size: 34; weight: 680 }
    T { anchors.left: parent.left; anchors.leftMargin: 18; y: 86; width: parent.width - 30; text: Sys.gpuBusy < 0 ? qsTr("No load reported") + (Sys.gpuFiles?.name ? " (" + Sys.gpuFiles.name + ")" : "") : Sys.gpuMemTotal ? Sys.bytes(Sys.gpuMem) + qsTr(" of ") + Sys.bytes(Sys.gpuMemTotal) : qsTr("Clock %1 MHz").arg(Math.round(Sys.gpuMhz)); size: 12; dim: true }
    Tap { anchors.fill: parent; onClicked: Actions.app("mission", "performance") }
}
