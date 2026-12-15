import QtQuick
import Quickshell
import qs.common

// Wi-Fi networks in reach. ScriptModel keeps the row of a network while the list changes around it (a plain array as model
// destroys and rebuilds every row each time a signal strength moves).
Column {
    id: root
    property string screenName: ""
    spacing: 3
    Repeater {
        model: ScriptModel { values: Net.networks.slice(0, 24) }
        Rectangle {
            id: row
            required property var modelData
            readonly property var n: modelData
            readonly property bool joining: WifiJoin.busy && WifiJoin.ssid === (n?.name ?? "")
            width: root.width; height: 46; radius: 12
            color: n?.connected ? Theme.alpha(Theme.accent, 0.4) : tap.hot ? Theme.hover : "transparent"
            Icon { anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; name: ["wifi_1_bar", "wifi_1_bar", "wifi_2_bar", "wifi"][Net.level(row.n?.signalStrength ?? 0)]; size: 20 }
            T { anchors.left: parent.left; anchors.leftMargin: 44; width: parent.width - 190; anchors.verticalCenter: parent.verticalCenter; text: row.n?.name ?? ""; size: 14; weight: 540; elide: Text.ElideRight }
            Row { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 8
                T { anchors.verticalCenter: parent.verticalCenter; text: row.n?.connected ? qsTr("Connected") : row.joining || row.n?.stateChanging ? qsTr("Connecting…") : row.n?.known ? qsTr("Saved") : ""; size: 12; dim: true }
                Icon { anchors.verticalCenter: parent.verticalCenter; visible: !Net.isOpen(row.n); name: "lock"; size: 15; color: Theme.text2 } }
            Tap { id: tap; anchors.fill: parent; onClicked: { if (!row.n) return; if (row.n.connected) row.n.disconnect(); else { WifiJoin.start(row.n, root.screenName); if (WifiJoin.dialog) Panels.close() } } }
        }
    }
    T { visible: !Net.networks.length; text: Net.wifiOn ? qsTr("Looking for networks…") : qsTr("Wi-Fi is off"); dim: true; height: 40 }
}
