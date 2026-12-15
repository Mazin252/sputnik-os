import QtQuick
import Quickshell
import qs.common

// Bluetooth devices: known ones first, then what the search finds. Searching starts and stops with this list (QuickSettings.qml).
Column {
    id: root
    property string screenName: ""
    spacing: 3
    Repeater {
        model: ScriptModel { values: Net.btDevices }
        Rectangle {
            id: row
            required property var modelData
            readonly property var d: modelData
            readonly property bool joining: BtJoin.busy && BtJoin.path === (d?.dbusPath ?? "")
            width: root.width; height: 46; radius: 12
            color: d?.connected ? Theme.alpha(Theme.accent, 0.4) : tap.hot ? Theme.hover : "transparent"
            Icon { anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; name: Net.btIcon(row.d?.icon ?? ""); size: 20 }
            T { anchors.left: parent.left; anchors.leftMargin: 44; width: parent.width - 200; anchors.verticalCenter: parent.verticalCenter; text: row.d ? row.d.name || row.d.address : ""; size: 14; weight: 540 }
            Tap { id: tap; anchors.fill: parent; onClicked: { if (!row.d) return; if (row.d.connected) row.d.disconnect(); else { BtJoin.start(row.d, root.screenName); if (BtJoin.dialog) Panels.close() } } }
            Row { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 6
                T { anchors.verticalCenter: parent.verticalCenter; size: 12; dim: true
                    text: !row.d ? "" : row.d.connected ? qsTr("Connected") + (row.d.batteryAvailable ? " · " + Math.round(row.d.battery * 100) + " %" : "") : row.joining ? qsTr("Connecting…") : row.d.paired ? qsTr("Paired") : qsTr("New") }
                Btn { visible: !!row.d && row.d.paired && !row.d.connected && !row.joining; anchors.verticalCenter: parent.verticalCenter; size: 28; round: true; icon: "delete"; iconSize: 17; tint: Theme.text2; onClicked: row.d.forget() } }
        }
    }
    T { visible: !Net.btDevices.length; text: !Net.btOn ? qsTr("Bluetooth is off") : qsTr("Looking for devices… Switch on pairing mode on the device."); dim: true; height: 40; width: parent.width }
}
