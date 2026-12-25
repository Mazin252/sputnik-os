//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.common
import qs.ui

// A double click on an AppImage or a Windows program ends here: what it is, where it came from, and what will happen.
ShellRoot {
    id: shell
    readonly property string file: Quickshell.env("SPUTNIK_FILE") ?? ""
    property var i: ({})
    property string state_: "look"          // look | ask | work | done | failed
    property string line: ""
    property string added: ""
    readonly property bool image: i.kind === "appimage"
    readonly property bool win_: i.kind === "exe" || i.kind === "msi"
    Run { id: look; auto: true; command: ["/usr/lib/sputnik/foreign", "info", shell.file]; onDone: (o, c) => { const m = {}; for (const l of o.split("\n")) { const k = l.indexOf("="); if (k > 0) m[l.slice(0, k)] = l.slice(k + 1) } shell.i = m; shell.added = m.added ?? ""; if (shell.state_ === "look") shell.state_ = c === 0 ? "ask" : "failed"; else if (shell.state_ === "work" && m.bottles === "yes") shell.windows() } }
    Run { id: add; command: ["/usr/lib/sputnik/foreign", "add", shell.file]; onDone: (o, c) => { if (c !== 0) { shell.line = add.err.trim(); shell.state_ = "failed"; return } shell.added = o.trim(); shell.state_ = "done"; if (Config.d.storeDock) Quickshell.execDetached(["sputnik-ipc", "dock", "add", shell.added]) } }
    Process { id: bottles; command: ["/usr/lib/sputnik/store", "install", "com.usebottles.bottles"]; stdout: SplitParser { onRead: l => { if (l.trim()) shell.line = l.trim() } } stderr: SplitParser { onRead: l => { if (l.trim()) shell.line = l.trim() } }
        onExited: c => { if (c === 0) look.go(); else shell.state_ = "failed" } }
    function windows() { Quickshell.execDetached(["sh", "-c", '/usr/lib/sputnik/foreign trust "$1"; exec /usr/lib/sputnik/foreign windows "$1"', "x", file]); Qt.quit() }
    function open() { Quickshell.execDetached(["gtk-launch", added]); Qt.quit() }
    AppWindow {
        id: win
        name: qsTr("Open a program")
        iconName: "sputnik-store"
        w: 620; h: 470
        pages: [{ id: "main", name: qsTr("Open a program"), icon: "deployed_code", page: main }]
        Component { id: main; Item {
            Column {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 26; topMargin: 6 }
                spacing: 14
                Row { width: parent.width; spacing: 18
                    Rectangle { width: 76; height: 76; radius: 18; color: Theme.fill
                        Image { id: pic; anchors { fill: parent; margins: 8 } fillMode: Image.PreserveAspectFit; sourceSize: Qt.size(128, 128); mipmap: true; source: shell.i.icon ? "file://" + shell.i.icon : "" }
                        Icon { visible: pic.status !== Image.Ready; anchors.centerIn: parent; name: shell.win_ ? "grid_view" : "deployed_code"; size: 38; color: Theme.accent } }
                    Column { width: parent.width - 94; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                        T { width: parent.width; text: shell.i.name ?? shell.file.split("/").pop(); size: 21; weight: 650 }
                        T { width: parent.width; visible: !!shell.i.about; text: shell.i.about ?? ""; size: 13; dim: true }
                        T { width: parent.width; text: (shell.image ? "AppImage" : shell.win_ ? qsTr("Windows program") : "") + (shell.i.size ? "  ·  " + Math.max(1, Math.round(shell.i.size / 1e6)) + qsTr(" MB") : ""); size: 12; dim: true } } }
                Rectangle { visible: shell.i.net === "yes" && shell.state_ === "ask" && !shell.added; width: parent.width; height: wt.implicitHeight + 26; radius: 14; color: Theme.alpha(Theme.warning, 0.14); border.width: 1; border.color: Theme.alpha(Theme.warning, 0.5)
                    Icon { id: wi; anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter } name: "warning"; size: 24; color: Theme.warning }
                    T { id: wt; anchors { left: wi.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } wrapMode: Text.Wrap; maximumLineCount: 5; size: 13
                        text: (shell.i.host ? qsTr("This file came from %1.").arg(shell.i.host) : qsTr("This file came from the internet.")) + " " + qsTr("Nobody has checked it. A bad program can read or delete your files. Open it only if you trust where it comes from.") } }
                T { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 6; size: 13; dim: true; lineHeight: 1.15
                    text: shell.state_ === "look" ? qsTr("Looking at the file…") : shell.state_ === "failed" ? qsTr("That did not work.") + (shell.line ? "\n" + shell.line : "")
                        : shell.state_ === "done" ? qsTr("It is among your apps now. The downloaded file is no longer needed.")
                        : shell.state_ === "work" ? qsTr("Installing Bottles. This happens only once.") + "\n" + shell.line
                        : shell.image ? shell.added ? qsTr("An app with this name is already among your apps. Adding it again replaces it with this file.") : qsTr("Sputnik keeps a copy and puts it among your apps and on the dock.")
                        : shell.win_ ? qsTr("Runs through Bottles, a helper that lets Windows programs work here. Many work, not all: Photoshop, Microsoft Office and games with strict cheat protection usually do not.") + (shell.i.bottles === "no" ? "\n" + qsTr("Bottles is not installed yet. It is free and comes from Flathub.") : "")
                        : qsTr("Sputnik does not know this kind of file.") }
            }
            Row { anchors { right: parent.right; bottom: parent.bottom; margins: 24 } spacing: 10
                Btn { text: shell.state_ === "done" || shell.state_ === "failed" ? qsTr("Close") : qsTr("Cancel"); kind: "fill"; size: 40; onClicked: Qt.quit() }
                Btn { visible: shell.state_ === "ask" && shell.added !== ""; text: qsTr("Replace"); kind: "fill"; size: 40; enabled: !add.running; onClicked: add.go() }
                Btn { visible: shell.state_ === "ask" && shell.image && shell.added === ""; text: add.running ? qsTr("Adding…") : qsTr("Add to my apps"); kind: "accent"; size: 40; enabled: !add.running; onClicked: add.go() }
                Btn { visible: shell.added !== "" && (shell.state_ === "ask" || shell.state_ === "done"); text: qsTr("Open"); kind: "accent"; size: 40; onClicked: shell.open() }
                Btn { visible: shell.state_ === "ask" && shell.win_; text: shell.i.bottles === "yes" ? qsTr("Open with Bottles") : qsTr("Install Bottles and open"); kind: "accent"; size: 40; onClicked: { if (shell.i.bottles === "yes") shell.windows(); else { shell.state_ = "work"; bottles.running = true } } } }
        } }
    }
}
