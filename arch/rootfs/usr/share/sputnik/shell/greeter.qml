import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import QtQuick
import qs.common
import qs.ui

// Login screen (design: the boot concept video).
ShellRoot {
    id: shell
    property var users: []
    property string error: ""
    property string secret: ""
    property bool busy: false
    Run { auto: true; command: ["sh", "-c", "getent passwd | awk -F: '$3>=1000 && $3<60000 {split($5,g,\",\"); print $1\"\\t\"g[1]}'"]; onDone: (o, c) => shell.users = o.trim().split("\n").filter(x => x).map(l => l.split("\t")) }
    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) { if (responseRequired) Greetd.respond(shell.secret); else { if (error) shell.error = message; Greetd.respond("") } }
        function onAuthFailure(message) { shell.busy = false; shell.secret = ""; shell.error = qsTr("Wrong name or password") }
        function onError(e) { shell.busy = false; shell.secret = ""; if (!shell.error) shell.error = qsTr("Could not sign in") }
        function onReadyToLaunch() { shell.secret = ""; mark.running = true; Greetd.launch(["/usr/bin/sputnik-session"]) }
    }
    Process { id: mark; command: ["sh", "-c", "touch \"$XDG_RUNTIME_DIR/greeter-done\""] }
    function login(u, p) { if (busy || !u) return; error = ""; busy = true; secret = p; if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession(); Greetd.createSession(u) }
    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "#000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        Image { id: bg; anchors.fill: parent; source: "file:///usr/share/wallpapers/sputnik/lunar-lake.jpg"; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(win.width, 0) }
        Blurred { anchors.fill: parent; source: bg.source; opacity: 0.9 }
        Rectangle { anchors.fill: parent; color: "#060e1b"; opacity: 0.35 }
        Rectangle { id: veil; anchors.fill: parent; color: "#000000"; z: 9; NumberAnimation on opacity { from: 1; to: 0; duration: 700; easing.type: Easing.OutCubic } visible: opacity > 0 }
        T { anchors { left: parent.left; top: parent.top; margins: 26 } text: "SPUTNIK OS"; size: 15; weight: 640; color: "#eef3fd"; font.letterSpacing: 1.5 }
        Row { anchors { right: parent.right; top: parent.top; margins: 26 } spacing: 14; Btn { text: Lang.code === "ar" ? "English" : "العربية"; icon: "language"; tint: "#eef3fd"; anchors.verticalCenter: parent.verticalCenter; onClicked: Lang.toggle() } T { anchors.verticalCenter: parent.verticalCenter;  text: Time.fmt(Time.now, "ddd d MMM   HH:mm"); size: 15; weight: 560; color: "#eef3fd" } }
        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 400; height: c.implicitHeight + 76; radius: 28
            color: "#a6142440"; border.width: 1; border.color: "#33ffffff"
            NumberAnimation on scale { from: 0.95; to: 1; duration: 700; easing.type: Easing.OutCubic }
            Column {
                id: c
                LayoutMirroring.enabled: Lang.rtl
                LayoutMirroring.childrenInherit: true
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 38 }
                spacing: 13
                Item { anchors.horizontalCenter: parent.horizontalCenter; width: 92; height: fc.has ? 92 : 66
                    Star { visible: !fc.has; dim: 66; anchors.centerIn: parent }
                    Face { id: fc; visible: has; dim: 92; path: /^[a-z][a-z0-9_-]*$/.test(un.text) ? "/var/lib/sputnik/faces/" + un.text + ".png" : "" } }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: qsTr("Welcome to Sputnik"); size: 25; weight: 640; color: "#fff"; topPadding: 8 }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: "ZERO GRAVITY"; font.letterSpacing: 3; size: 13; color: "#b4c3de"; bottomPadding: 10 }
                Row { visible: shell.users.length > 1; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8; Repeater { model: shell.users; Btn { required property var modelData; text: modelData[1] || modelData[0]; kind: "fill"; checked: un.text === modelData[0]; onClicked: { un.text = modelData[0]; pw.input.forceActiveFocus() } } } }
                Field { id: un; width: parent.width; height: 48; icon: "person"; hint: qsTr("Account name"); text: shell.users[0]?.[0] ?? ""; onAccepted: pw.input.forceActiveFocus() }
                Field { id: pw; width: parent.width; height: 48; icon: "lock"; hint: qsTr("Password"); password: true; enabled: !shell.busy; onAccepted: t => { shell.login(un.text, t); text = "" } Component.onCompleted: input.forceActiveFocus() }
                T { width: parent.width; text: shell.error; visible: shell.error !== ""; size: 13; color: "#ff9aa6"; horizontalAlignment: Text.AlignHCenter }
                Btn { width: parent.width; size: 48; text: shell.busy ? qsTr("Signing in…") : qsTr("Sign in"); kind: "accent"; enabled: !shell.busy; onClicked: { shell.login(un.text, pw.text); pw.text = "" } }
            }
        }
        Row { anchors { horizontalCenter: parent.horizontalCenter; top: card.bottom; topMargin: 22 } spacing: 8; Btn { text: qsTr("Larger text"); icon: "accessibility_new"; tint: "#dfe8fa"; onClicked: Config.d.largeText = !Config.d.largeText } Btn { text: qsTr("Restart"); icon: "restart_alt"; tint: "#dfe8fa"; onClicked: Actions.reboot() } Btn { text: qsTr("Shut down"); icon: "power_settings_new"; tint: "#dfe8fa"; onClicked: Actions.shutdown() } }
    }
}
