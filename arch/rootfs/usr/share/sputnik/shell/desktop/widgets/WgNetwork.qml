import QtQuick
import qs.common
import qs.ui

// Connection and traffic. The graph is scaled to the busiest moment shown.
Item {
    id: root
    property var host
    Component.onCompleted: Sys.users++
    Component.onDestruction: Sys.users--
    readonly property real top_: Math.max(20000, ...Sys.downHist, ...Sys.upHist)
    Graph { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1; bottomMargin: 12 } height: parent.height * 0.46; values: Sys.downHist.map(v => v / root.top_); opacity: 0.55; tone: Theme.dark ? Qt.lighter(Theme.accent, 1.2) : Theme.accent }
    Graph { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1; bottomMargin: 12 } height: parent.height * 0.46; values: Sys.upHist.map(v => v / root.top_); opacity: 0.4; tone: Theme.brand }
    Row { anchors.left: parent.left; anchors.leftMargin: 20; y: 16; spacing: 10; Icon { name: Net.icon; size: 22; anchors.verticalCenter: parent.verticalCenter } T { width: root.width - 80; text: Net.label; size: 15; weight: 620; anchors.verticalCenter: parent.verticalCenter } }
    Row { anchors.left: parent.left; anchors.leftMargin: 20; y: 50; spacing: 26
        Row { spacing: 6; Icon { name: "arrow_downward"; size: 17; color: Theme.dark ? Qt.lighter(Theme.accent, 1.35) : Theme.accent; anchors.verticalCenter: parent.verticalCenter } T { text: Sys.bytes(Sys.down) + "/s"; size: 17; weight: 640; anchors.verticalCenter: parent.verticalCenter } }
        Row { spacing: 6; Icon { name: "arrow_upward"; size: 17; color: Theme.brand; anchors.verticalCenter: parent.verticalCenter } T { text: Sys.bytes(Sys.up) + "/s"; size: 17; weight: 640; anchors.verticalCenter: parent.verticalCenter } } }
    Tap { anchors.fill: parent; onClicked: Panels.show("quicksettings") }
}
