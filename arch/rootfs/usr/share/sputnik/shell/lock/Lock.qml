import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.common
import qs.ui

// Lock screen. Uses ext-session-lock: the compositor itself hides everything, and stays locked even if this process dies.
Scope {
    id: root
    property string error: ""
    property bool checking: false
    property bool leaving: false
    property int tries: 0
    readonly property string flag: Quickshell.env("XDG_RUNTIME_DIR") + "/sputnik-locked"
    Connections { target: LockState; function onLockingChanged() { if (LockState.locking && !session.locked) { root.leaving = false; root.error = ""; begin.restart() } } }
    // let the widgets fade first, then lock
    Timer { id: begin; interval: Motion.on ? 170 : 1; onTriggered: { session.locked = true; LockState.locked = true; mark.command = ["touch", root.flag]; mark.running = true } }
    Process { id: mark }
    // after a crash the shell restarts into the locked state again
    Process { running: true; command: ["test", "-e", root.flag]; onExited: c => { if (c === 0) LockState.locking = true } }
    function unlock() { leaving = true; out.restart() }
    Timer { id: out; interval: Motion.on ? 260 : 1; onTriggered: { session.locked = false; LockState.locking = false; LockState.locked = false; mark.command = ["rm", "-f", root.flag]; mark.running = true } }
    property string secret: ""
    function check(t) { if (checking) return; secret = t; checking = true; error = ""; pam.start() }
    PamContext {
        id: pam
        config: "login"
        onPamMessage: { if (responseRequired) respond(root.secret) }
        onCompleted: r => { root.checking = false; root.secret = ""; if (r === PamResult.Success) { root.tries = 0; root.unlock() } else { root.tries++; root.error = r === PamResult.MaxTries ? qsTr("Too many attempts. Wait a moment.") : qsTr("Wrong password") } }
        onError: e => { root.checking = false; root.error = qsTr("Could not check the password") }
    }
    WlSessionLock {
        id: session
        surface: WlSessionLockSurface {
            id: surf
            color: "#05080f"
            property real k: 0
            readonly property bool active: !root.leaving
            NumberAnimation on k { id: kin; from: 0; to: 1; duration: 520 * Math.max(0.01, Motion.k); easing.type: Easing.OutCubic }
            NumberAnimation { id: kout; target: surf; property: "k"; to: 0; duration: 250 * Math.max(0.01, Motion.k); easing.type: Easing.InOutCubic }
            Connections { target: root; function onLeavingChanged() { if (root.leaving) kout.start() } }
            property bool aod: false
            Timer { id: aodTimer; running: Config.d.lockAod && !surf.aod && pw.text === ""; interval: 30000; onTriggered: surf.aod = true }
            function wake() { surf.aod = false; aodTimer.restart() }

            Image {
                id: wall
                anchors.fill: parent
                source: "file://" + (Config.d.lockWallpaper || Config.d.wallpaper)
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(surf.width, 0)
                scale: 1.07 - 0.07 * (1 - surf.k)
            }
            // a small, pre-blurred copy fades in over the sharp one: a real blur that costs almost nothing
            Blurred { anchors.fill: wall; scale: wall.scale; visible: Config.d.lockBlur; source: wall.source; opacity: surf.k * 0.97 }
            Rectangle { anchors.fill: parent; color: "#050a14"; opacity: surf.k * 0.42 }
            Rectangle { anchors.fill: parent; color: "#000"; opacity: surf.aod ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 700 } } }

            Item {
                anchors.fill: parent
                opacity: surf.k
                // clock
                Column {
                    id: clock
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: surf.height * (Config.d.lockClock === "stacked" ? 0.14 : 0.2) + (1 - surf.k) * 40
                    spacing: 4
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Time.fmt(Time.now, "dddd, d MMMM"); color: "#e8effc"; font.family: Theme.font; font.weight: 500; font.pixelSize: surf.height * 0.026 }
                    Text {
                        visible: Config.d.lockClock !== "analog"
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Config.d.lockClock === "stacked" ? Time.fmt(Time.now, "HH\nmm") : Time.hm
                        color: "#ffffff"; horizontalAlignment: Text.AlignHCenter
                        font.family: Theme.font; font.weight: Config.d.lockClock === "stacked" ? 750 : 280
                        font.pixelSize: surf.height * (Config.d.lockClock === "stacked" ? 0.185 : 0.17); font.letterSpacing: -surf.height * 0.004; lineHeight: 0.86
                        font.features: { "tnum": 1 }
                    }
                    Item { visible: Config.d.lockClock === "analog"; width: surf.height * 0.3; height: width
                        Loader { active: parent.visible; anchors.fill: parent; source: "../desktop/widgets/WgClockAnalog.qml" } }
                }
                // notifications: count per app only, never their text
                Row {
                    visible: Config.d.lockNotifications && Notifs.unread > 0 && !surf.aod
                    anchors { horizontalCenter: parent.horizontalCenter; top: clock.bottom; topMargin: 26 }
                    spacing: 8
                    Repeater { model: [...new Set(Notifs.history.filter(n => !n.read).map(n => n.app))].slice(0, 4)
                        Rectangle { required property string modelData; height: 36; width: lt.implicitWidth + 30; radius: 18; color: "#40101c30"; border.width: 1; border.color: "#30ffffff"; T { id: lt; anchors.centerIn: parent; text: modelData; size: 13; color: "#eef3fd" } } }
                }
                // bottom bar: status, password, power
                Rectangle {
                    id: pill
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: surf.height - height - surf.height * 0.07 + (1 - surf.k) * 50
                    width: 560; height: 62; radius: 31
                    color: "#66101a2c"; border.width: 1; border.color: root.error ? Theme.error : "#33ffffff"
                    opacity: surf.aod ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 400 } }
                    Rectangle { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 46; height: 46; radius: 23; color: Theme.accent; Star { dim: 24; hi: "#fff"; lo: "#ffdfe3"; anchors.centerIn: parent } }
                    Column { anchors.left: parent.left; anchors.leftMargin: 68; anchors.verticalCenter: parent.verticalCenter; width: 120
                        T { width: parent.width; text: Quickshell.env("USER") || "user"; size: 14; weight: 620; color: "#fff" }
                        T { width: parent.width; text: root.error || (root.checking ? qsTr("Checking…") : qsTr("Locked")); size: 11; color: root.error ? "#ff9aa6" : "#b9c7e2" } }
                    TextInput {
                        id: pw
                        anchors { left: parent.left; leftMargin: 196; right: go.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        height: 40; verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password; color: "#fff"; font.pixelSize: 17; font.family: Theme.font; clip: true; focus: true
                        enabled: !root.checking && surf.active
                        onEnabledChanged: if (enabled) forceActiveFocus()
                        Component.onCompleted: forceActiveFocus()
                        onAccepted: { root.check(text); text = "" }
                        Keys.onEscapePressed: text = ""
                        onTextChanged: { surf.wake(); if (text) root.error = "" }
                        T { anchors.fill: parent; visible: !pw.text; text: qsTr("Enter password"); size: 14; color: "#9fb0cf" }
                    }
                    Btn { id: go; anchors { right: lp.left; rightMargin: 8; verticalCenter: parent.verticalCenter } size: 42; round: true; kind: "accent"; icon: "arrow_forward"; onClicked: { root.check(pw.text); pw.text = "" } }
                    Row { id: lp; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        Btn { size: 40; round: true; icon: "bedtime"; tint: "#dfe8fa"; onClicked: Actions.suspend() }
                        Btn { size: 40; round: true; icon: "power_settings_new"; tint: "#dfe8fa"; onClicked: if (armed) Actions.shutdown(); else { armed = true; root.error = qsTr("Press again to shut down") } property bool armed: false } }
                    SequentialAnimation { id: shake; NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: -12; duration: 55 } NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: 12; duration: 90 } NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: -7; duration: 80 } NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: 0; duration: 70 } }
                    Connections { target: root; function onTriesChanged() { if (root.tries) shake.start() } }
                }
                Row { anchors { top: parent.top; right: parent.right; margins: 22 } spacing: 12; opacity: surf.aod ? 0 : 0.9
                    T { text: Config.d.kbLayout.split(",")[0].toUpperCase(); size: 13; color: "#fff"; height: 20 } Icon { name: Net.icon; size: 20; color: "#fff" } Icon { visible: Net.hasBattery; name: Net.batteryIcon; size: 20; color: "#fff" } }
            }
            MouseArea { anchors.fill: parent; z: -1; hoverEnabled: true; onPositionChanged: surf.wake(); onClicked: pw.forceActiveFocus() }
        }
    }
    // idle handling
    IdleMonitor { enabled: Config.d.idleLock > 0; timeout: Config.d.idleLock * 60; onIsIdleChanged: if (isIdle) LockState.locking = true }
    IdleMonitor { enabled: Config.d.idleScreen > 0; timeout: Config.d.idleScreen * 60; onIsIdleChanged: Hypr.lua(`hl.dispatch(hl.dsp.dpms({ action = "${isIdle ? "off" : "on"}" }))`) }
}
