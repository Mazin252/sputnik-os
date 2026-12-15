import QtQuick
import qs.common
import qs.ui

// Processor load of the last minutes
Item {
    id: root
    property var host
    Component.onCompleted: { Sys.users++ }
    Component.onDestruction: { Sys.users-- }
    Graph { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1; bottomMargin: 12 } height: parent.height * 0.42; values: Sys.cpuHist; opacity: 0.55; tone: Theme.dark ? Qt.lighter(Theme.accent, 1.2) : Theme.accent }
    Row { anchors.left: parent.left; anchors.leftMargin: 18; y: 15; spacing: 8; Icon { name: "memory"; size: 18; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter } T { text: qsTr("Processor"); size: 13; weight: 560; dim: true; anchors.verticalCenter: parent.verticalCenter } }
    T { anchors.left: parent.left; anchors.leftMargin: 18; y: 42; width: parent.width - 30; text: Math.round(Sys.cpu * 100) + "%"; size: 34; weight: 680 }
    T { anchors.left: parent.left; anchors.leftMargin: 18; y: 86; width: parent.width - 30; text: qsTr("Load %1").arg(Sys.load.toFixed(2)); size: 12; dim: true }
    Tap { anchors.fill: parent; onClicked: Actions.app("mission", "performance") }
}
