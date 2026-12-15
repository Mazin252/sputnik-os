import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.ui

// Bluetooth pairing dialog: code to compare, code to type, progress, errors. Like the Wi-Fi dialog it belongs to no list or panel.
Scope {
    LazyLoader {
        active: BtJoin.dialog
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === BtJoin.screenName) ?? Quickshell.screens[0]
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            implicitWidth: 440
            implicitHeight: c.implicitHeight + 56
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sputnik-popup"
            WlrLayershell.keyboardFocus: Panels.open === "" && !WifiJoin.dialog ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            readonly property string p: BtJoin.phase
            readonly property bool good: p === "connected" || p === "paired"
            readonly property bool question: p === "confirm" || p === "allow"
            function go() { if (question) BtJoin.answer(true); else if (BtJoin.asks) { BtJoin.send(f.text); f.text = "" } else if (p === "failed") BtJoin.retry() }
            Glass {
                anchors.fill: parent; radius: Theme.radius + 8; strength: 1.5; own: Config.d.opPopup; strongLine: true
                LayoutMirroring.enabled: Lang.rtl
                LayoutMirroring.childrenInherit: true
                Item { id: keys; focus: !BtJoin.asks; Keys.onEscapePressed: BtJoin.cancel(); Keys.onReturnPressed: win.go(); Keys.onEnterPressed: win.go(); Component.onCompleted: forceActiveFocus() }
                Column {
                    id: c
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 30 }
                    spacing: 14
                    Icon { name: win.good ? "check_circle" : Net.btIcon(BtJoin.icon); size: 46; color: Theme.accent; anchors.horizontalCenter: parent.horizontalCenter }
                    T { width: parent.width; text: BtJoin.name; size: 19; weight: 640; horizontalAlignment: Text.AlignHCenter }
                    Item {
                        width: parent.width; height: 92
                        T { id: say; width: parent.width; height: BtJoin.code || BtJoin.asks ? 36 : 92; wrapMode: Text.Wrap; maximumLineCount: 3; size: 13; horizontalAlignment: Text.AlignHCenter
                            color: win.p === "failed" ? Theme.error : Theme.text2
                            text: ({ pairing: qsTr("Pairing…"), connecting: qsTr("Connecting…"), confirm: qsTr("Does the other device show this code?"), allow: qsTr("Pair with this device?"), show: qsTr("Type this code on the other device, then press Enter there"),
                                     pin: qsTr("Type the code of the device. Often it is 0000 or 1234"), passkey: qsTr("Type the code the other device shows"), connected: qsTr("Connected"), paired: qsTr("Paired"), failed: BtJoin.error })[win.p] ?? "" }
                        T { visible: BtJoin.code !== "" && (win.p === "confirm" || win.p === "show"); y: 42; width: parent.width; height: 46; text: BtJoin.code; size: 34; weight: 680; font.letterSpacing: 6; horizontalAlignment: Text.AlignHCenter }
                        Field { id: f; visible: BtJoin.asks; y: 44; width: parent.width; height: 44; icon: "lock"; hint: qsTr("Code"); onAccepted: win.go(); input.Keys.onEscapePressed: BtJoin.cancel(); onVisibleChanged: if (visible) input.forceActiveFocus(); else keys.forceActiveFocus() }
                    }
                    Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
                        Btn { size: 40; text: win.question ? qsTr("No") : qsTr("Cancel"); kind: "fill"; enabled: !win.good; onClicked: { if (win.question) BtJoin.answer(false); BtJoin.cancel() } }
                        Btn { size: 40; visible: win.question || BtJoin.asks || win.p === "failed"; text: win.question ? qsTr("Yes, pair") : win.p === "failed" ? qsTr("Try again") : qsTr("Continue"); kind: "accent"; enabled: !BtJoin.asks || f.text !== ""; onClicked: win.go() } }
                }
            }
        }
    }
}
