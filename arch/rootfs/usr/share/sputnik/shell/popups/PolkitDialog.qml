import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import qs.common
import qs.ui

// Administrator password prompt (polkit authentication agent).
Scope {
    id: scope
    PolkitAgent { id: agent }
    LazyLoader {
        active: agent.isActive
        PanelWindow {
            id: win
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sputnik-overlay"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.background, 0.5) }
            Glass {
                anchors.centerIn: parent; width: 430; height: c.implicitHeight + 56; radius: 26; strength: 1.6; own: Config.d.opPopup; strongLine: true
                Column {
                    id: c
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 30 }
                    spacing: 14
                    Icon { name: "shield"; size: 46; color: Theme.accent; anchors.horizontalCenter: parent.horizontalCenter }
                    T { width: parent.width; text: qsTr("Permission needed"); size: 19; weight: 640; horizontalAlignment: Text.AlignHCenter }
                    T { width: parent.width; text: agent.flow?.message ?? ""; size: 13; dim: true; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; maximumLineCount: 4 }
                    Field { id: pw; width: parent.width; height: 46; icon: "lock"; hint: agent.flow?.inputPrompt || qsTr("Password"); password: !(agent.flow?.responseVisible ?? false); onAccepted: t => { agent.flow.submit(t); text = "" } Component.onCompleted: input.forceActiveFocus(); input.Keys.onEscapePressed: agent.flow.cancelAuthenticationRequest() }
                    T { width: parent.width; visible: text !== ""; text: agent.flow?.failed ? qsTr("That password was not right. Try again.") : agent.flow?.supplementaryMessage ?? ""; size: 12; color: Theme.error; horizontalAlignment: Text.AlignHCenter }
                    Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
                        Btn { size: 40; text: qsTr("Cancel"); kind: "fill"; onClicked: agent.flow.cancelAuthenticationRequest() }
                        Btn { size: 40; text: qsTr("Allow"); kind: "accent"; onClicked: { agent.flow.submit(pw.text); pw.text = "" } } }
                }
            }
        }
    }
}
