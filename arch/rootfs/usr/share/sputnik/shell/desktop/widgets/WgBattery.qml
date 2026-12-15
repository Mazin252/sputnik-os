import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    property var host
    readonly property real left_: !Net.hasBattery ? 0 : Net.charging ? Net.battery.timeToFull : Net.battery.timeToEmpty
    function span(s) { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return h ? qsTr("%1 h %2 min").arg(h).arg(m) : qsTr("%1 min").arg(m) }
    Row { anchors.left: parent.left; anchors.leftMargin: 18; y: 15; spacing: 8; Icon { name: Net.hasBattery ? Net.batteryIcon : "power"; size: 18; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter } T { text: qsTr("Battery"); size: 13; weight: 560; dim: true; anchors.verticalCenter: parent.verticalCenter } }
    T { anchors.left: parent.left; anchors.leftMargin: 18; y: 42; text: Net.hasBattery ? Math.round(Net.charge * 100) + "%" : "–"; size: 34; weight: 680 }
    T { anchors.left: parent.left; anchors.leftMargin: 18; y: 86; width: parent.width - 30; size: 12; dim: true; wrapMode: Text.Wrap; maximumLineCount: 2
        text: !Net.hasBattery ? qsTr("This computer has no battery") : Net.charging ? (root.left_ > 60 ? qsTr("Full in %1").arg(root.span(root.left_)) : qsTr("Plugged in")) : root.left_ > 60 ? qsTr("%1 left").arg(root.span(root.left_)) : Net.powerName }
    Meter { visible: Net.hasBattery; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 18 } height: 9; value: Net.charge; tone: Net.charge < 0.15 && !Net.charging ? Theme.error : Net.charging ? Theme.success : Theme.accent }
    Tap { anchors.fill: parent; onClicked: Panels.show("quicksettings") }
}
