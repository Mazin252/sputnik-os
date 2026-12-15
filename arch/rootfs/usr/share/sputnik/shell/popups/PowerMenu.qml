import QtQuick
import qs.common
import qs.ui

Popup {
    id: pop
    name: "power"
    pw: 640; ph: 250
    content: Item {
        id: root
        property int sel: 0
        property string armed: ""
        focus: true
        readonly property var items: [["lock", qsTr("Lock"), () => LockState.locking = true], ["bedtime", qsTr("Sleep"), () => Actions.suspend()], ["logout", qsTr("Log out"), () => Actions.logout()], ["restart_alt", qsTr("Restart"), () => Actions.reboot()], ["power_settings_new", qsTr("Shut down"), () => Actions.shutdown()]]
        function go(i) { const it = items[i]; if (i >= 2 && armed !== it[1]) { armed = it[1]; return } Panels.close(); it[2]() }
        Keys.onPressed: e => { if (e.key === Qt.Key_Right) sel = Math.min(4, sel + 1); else if (e.key === Qt.Key_Left) sel = Math.max(0, sel - 1); else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) go(sel); else if (e.key === Qt.Key_Escape) Panels.close() }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: 22; text: root.armed ? qsTr("Press ") + root.armed + qsTr(" again to confirm") : qsTr("Session"); size: 17; weight: 620; color: root.armed ? Theme.warning : Theme.text }
        Row {
            anchors.centerIn: parent; anchors.verticalCenterOffset: 14; spacing: 10
            Repeater { model: root.items
                Rectangle {
                    required property var modelData
                    required property int index
                    width: 108; height: 128; radius: 22
                    readonly property bool hot: pt.hot || root.sel === index
                    color: root.armed === modelData[1] ? Theme.accent : hot ? Theme.hover : Theme.fill
                    border.width: 1; border.color: hot ? Theme.lineStrong : Theme.line
                    scale: pt.pressed ? 0.95 : pt.hot ? 1.04 : 1
                    Behavior on scale { NumberAnimation { duration: Motion.hover; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Motion.hover } }
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 28; name: modelData[0]; size: 38; color: index === 4 && root.armed !== modelData[1] ? Theme.error : Theme.text }
                    T { anchors.horizontalCenter: parent.horizontalCenter; y: 86; text: modelData[1]; size: 14; weight: 560 }
                    Tap { id: pt; anchors.fill: parent; onEntered: root.sel = index; onClicked: root.go(index) }
                } }
        }
    }
}
