import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.ui

// Wi-Fi password dialog. A window of its own: it does not belong to the quick settings, so neither a scan, nor a click elsewhere,
// nor a closing panel can take it away. Only Connect (after it worked) and Cancel close it.
Scope {
    LazyLoader {
        active: WifiJoin.dialog
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === WifiJoin.screenName) ?? Quickshell.screens[0]
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            implicitWidth: 440
            implicitHeight: c.implicitHeight + 56
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sputnik-popup"
            // while another panel is open it has the keyboard; afterwards the dialog asks for it again
            WlrLayershell.keyboardFocus: Panels.open === "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            function go() { if (!WifiJoin.busy && WifiJoin.phase !== "connected" && (!WifiJoin.needsPassword || !WifiJoin.problem(pw.text))) WifiJoin.submit(WifiJoin.needsPassword ? pw.text : "") }
            Connections { target: WifiJoin; function onPhaseChanged() { if (WifiJoin.phase === "connected") pw.text = ""; else if (WifiJoin.phase === "failed") pw.input.forceActiveFocus() } }
            Glass {
                anchors.fill: parent; radius: Theme.radius + 8; strength: 1.5; own: Config.d.opPopup; strongLine: true
                LayoutMirroring.enabled: Lang.rtl
                LayoutMirroring.childrenInherit: true
                Column {
                    id: c
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 30 }
                    spacing: 14
                    Icon { name: WifiJoin.phase === "connected" ? "check_circle" : "wifi"; size: 46; color: Theme.accent; anchors.horizontalCenter: parent.horizontalCenter }
                    T { width: parent.width; text: WifiJoin.ssid; size: 19; weight: 640; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
                    Field {
                        id: pw
                        visible: WifiJoin.needsPassword
                        width: parent.width; height: 46; icon: "lock"; hint: qsTr("Wi-Fi password"); password: true; canReveal: true
                        input.readOnly: WifiJoin.busy || WifiJoin.phase === "connected"      // not "disabled": that would lose the keyboard
                        onAccepted: win.go()
                        input.Keys.onEscapePressed: WifiJoin.cancel()
                        Component.onCompleted: input.forceActiveFocus()
                    }
                    // one area of fixed height for hint, progress, result and error, so that nothing jumps while typing
                    Item {
                        width: parent.width; height: 42
                        readonly property bool moving: WifiJoin.busy || WifiJoin.phase === "connected"
                        id: st
                        readonly property string hint: WifiJoin.phase === "failed" && WifiJoin.error ? WifiJoin.error : pw.text ? WifiJoin.problem(pw.text) : ""
                        Column {
                            visible: st.moving; width: parent.width; spacing: 9
                            T { width: parent.width; text: WifiJoin.phase === "connected" ? qsTr("Connected") : WifiJoin.stepText; size: 13; horizontalAlignment: Text.AlignHCenter }
                            Rectangle { width: parent.width; height: 5; radius: 2.5; color: Theme.fill
                                Rectangle { anchors.left: parent.left; width: parent.width * (WifiJoin.phase === "connected" ? 1 : WifiJoin.step / 5); height: parent.height; radius: 2.5; color: Theme.accent; Behavior on width { NumberAnimation { duration: Motion.slow; easing.type: Easing.OutCubic } } } }
                        }
                        T { visible: !st.moving; anchors.fill: parent; text: st.hint; size: 13; color: WifiJoin.phase === "failed" && WifiJoin.error ? Theme.error : Theme.text2; wrapMode: Text.Wrap; maximumLineCount: 2; horizontalAlignment: Text.AlignHCenter }
                    }
                    Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
                        Btn { size: 40; text: qsTr("Cancel"); kind: "fill"; enabled: WifiJoin.phase !== "connected"; onClicked: WifiJoin.cancel() }
                        Btn { size: 40; visible: WifiJoin.supported; text: WifiJoin.phase === "failed" ? qsTr("Try again") : qsTr("Connect"); kind: "accent"
                            enabled: !st.moving && (!WifiJoin.needsPassword || !WifiJoin.problem(pw.text)); onClicked: { win.go(); pw.input.forceActiveFocus() } } }
                }
            }
        }
    }
}
