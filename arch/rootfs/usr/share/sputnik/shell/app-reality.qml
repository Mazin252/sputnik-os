//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.common
import qs.ui

// Parallel Reality: work on a copy (or Git worktree) of a folder, compare, then keep or discard the changes.
ShellRoot {
    id: shell
    property var list: []
    property var sel: null
    property var changes: []
    property var picked: ({})
    property string diff: ""
    property string msg: ""
    function load() { ls.go(["sputnik-reality", "list"]) }
    function compare() { if (sel) df.go(["sputnik-reality", "changes", sel.id]) }
    Component.onCompleted: load()
    Run { id: ls; onDone: (o, c) => { shell.list = o.trim() ? o.trim().split("\n").map(l => { const p = l.split("\t"); return { id: p[0], kind: p[1], src: p[2], path: p[3] } }) : []; if (shell.sel) shell.sel = shell.list.find(x => x.id === shell.sel.id) ?? null; shell.compare() } }
    Run { id: df; onDone: (o, c) => { shell.changes = o.trim() ? o.trim().split("\n").map(l => ({ st: l[0], f: l.slice(2) })) : []; const p = {}; for (const x of shell.changes) p[x.f] = true; shell.picked = p; shell.diff = "" } }
    Run { id: one; onDone: (o, c) => shell.diff = o.slice(0, 20000) || "(no text difference)" }
    Run { id: act; onDone: (o, c) => { shell.msg = c === 0 ? o.trim().split("\n").pop() : act.err.trim() || qsTr("That did not work"); shell.load() } }
    Process { id: pick; command: ["/usr/lib/sputnik/pick-file", "folder"]; stdout: StdioCollector { onStreamFinished: if (text.trim()) act.go(["sputnik-reality", "create", text.trim()]) } }
    AppWindow {
        name: qsTr("Parallel Reality"); iconName: "sputnik-reality"; w: 1040; h: 680
        pages: [{ id: "m", name: "Parallel Reality", icon: "science", page: m }]
        Component { id: m; Item {
            Column { id: left; anchors.left: parent.left; anchors.leftMargin: 20; width: 290; spacing: 8
                Btn { text: qsTr("New from a folder…"); icon: "add"; kind: "accent"; size: 40; width: parent.width; onClicked: pick.running = true }
                Repeater { model: shell.list; Card { required property var modelData; width: parent.width; height: 70; color: shell.sel?.id === modelData.id ? Theme.alpha(Theme.accent, 0.38) : rt.hot ? Theme.hover : Theme.fill; Icon { anchors.left: parent.left; anchors.leftMargin: 16; y: 22; name: modelData.kind === "git" ? "account_tree" : "folder_copy"; size: 24 } T { anchors.left: parent.left; anchors.leftMargin: 54; y: 13; width: parent.width - 66; text: modelData.src.split("/").pop(); size: 14; weight: 600 } T { anchors.left: parent.left; anchors.leftMargin: 54; y: 36; width: parent.width - 66; text: (modelData.kind === "git" ? qsTr("Git worktree") : qsTr("Copy")) + " · " + modelData.id; size: 11; dim: true } Tap { id: rt; anchors.fill: parent; onClicked: { shell.sel = modelData; shell.compare() } } } }
                T { width: parent.width; text: qsTr("An experiment is a separate copy on this computer. It keeps your original files safe. It is not a sandbox: programs you start in it can still reach the rest of your files and the network."); size: 11.5; dim: true; wrapMode: Text.Wrap; elide: Text.ElideNone; maximumLineCount: 8; topPadding: 8 } }
            Card { anchors { left: left.right; leftMargin: 16; right: parent.right; rightMargin: 20; top: parent.top; bottom: parent.bottom; bottomMargin: 20 }
                Column { visible: shell.sel === null; anchors.centerIn: parent; spacing: 10; Icon { name: "science"; size: 56; color: Theme.text2; anchors.horizontalCenter: parent.horizontalCenter } T { text: qsTr("Choose an experiment, or make one"); size: 16; dim: true } }
                Item { visible: shell.sel !== null; anchors { fill: parent; margins: 18 }
                    T { width: parent.width - 300; text: shell.sel?.src ?? ""; size: 15; weight: 620; elide: Text.ElideMiddle } T { y: 22; text: shell.msg || shell.changes.length + qsTr(" changed files"); size: 12; dim: true; width: parent.width - 320 }
                    Row { anchors.right: parent.right; spacing: 6; Btn { icon: "folder_open"; kind: "fill"; onClicked: Apps.run(["thunar", shell.sel.path]) } Btn { icon: "terminal"; kind: "fill"; onClicked: Apps.run(["xfce4-terminal", "--working-directory=" + shell.sel.path]) } Btn { icon: "refresh"; kind: "fill"; onClicked: shell.compare() }
                        Btn { property bool sure: false; text: sure ? qsTr("Really discard?") : qsTr("Discard"); kind: sure ? "accent" : "fill"; onClicked: { if (!sure) { sure = true; return } sure = false; const id = shell.sel.id; shell.sel = null; act.go(["sputnik-reality", "discard", id]) } } }
                    ListView { id: cl; y: 50; width: 300; height: parent.height - 104; clip: true; model: shell.changes; delegate: Rectangle { required property var modelData; width: cl.width; height: 34; radius: 9; color: ch.hot ? Theme.hover : "transparent"
                        Rectangle { x: 6; width: 18; height: 18; radius: 5; anchors.verticalCenter: parent.verticalCenter; color: shell.picked[modelData.f] ? Theme.accent : "transparent"; border.width: 1.4; border.color: Theme.text2; Icon { anchors.centerIn: parent; visible: !!shell.picked[modelData.f]; name: "check"; size: 13; color: Theme.accentInk } }
                        T { anchors.left: parent.left; anchors.leftMargin: 34; width: 16; anchors.verticalCenter: parent.verticalCenter; text: modelData.st; size: 12; weight: 700; color: modelData.st === "A" ? Theme.success : modelData.st === "D" ? Theme.error : Theme.warning } T { anchors.left: parent.left; anchors.leftMargin: 54; width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; text: modelData.f; size: 12.5; elide: Text.ElideMiddle }
                        Tap { id: ch; anchors.fill: parent; onClicked: m => { if (m.x < 30) { const p = Object.assign({}, shell.picked); p[modelData.f] = !p[modelData.f]; shell.picked = p } else one.go(["sputnik-reality", "diff", shell.sel.id, modelData.f]) } } } }
                    Scroll { anchors.left: parent.left; anchors.leftMargin: 312; y: 50; width: parent.width - 312; height: parent.height - 104; T { width: parent.width - 8; text: shell.diff || qsTr("Click a file to see what changed"); size: 11.5; font.family: Theme.mono; wrapMode: Text.WrapAnywhere; elide: Text.ElideNone; lineHeight: 1.2 } }
                    Btn { anchors { right: parent.right; bottom: parent.bottom } size: 40; text: qsTr("Keep the ticked changes"); icon: "check"; kind: "accent"; enabled: shell.changes.some(c => shell.picked[c.f]); onClicked: act.go(["sputnik-reality", "keep", shell.sel.id, ...shell.changes.filter(c => shell.picked[c.f]).map(c => c.f)]) }
                } }
        } }
    }
}
