pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Clipboard history. The work is done by lib/sputnik/clip (one sleeping wl-paste); this reads its index.
Singleton {
    id: root
    property bool active: false            // set by shell.qml: only the desktop shell watches the clipboard
    property string dir: ""
    property var all: []                   // [{ id, kind, pinned, size, time, text, files }], pinned first
    readonly property string helper: "/usr/lib/sputnik/clip"
    function path(e) { return root.dir + "/" + e.id }
    function copy(e) { Quickshell.execDetached([helper, "copy", e.id]) }
    function pin(e) { Quickshell.execDetached([helper, "pin", e.id]) }
    function drop(e) { Quickshell.execDetached([helper, "drop", e.id]) }
    function clear() { Quickshell.execDetached([helper, "clear"]) }
    // like Windows: choosing an entry also pastes it into the program that was in front
    function paste(e) { copy(e); Panels.close(); later.restart() }
    Timer { id: later; interval: 260; onTriggered: Hypr.lua(`Sputnik.paste()`) }
    readonly property var wanted: [helper, "watch", Config.d.clipKeep ? "disk" : "memory", String(Config.d.clipLimit), Config.d.clipImages ? "1" : "0"]
    Timer { id: again; interval: 500 }
    Process {
        id: watch
        command: root.wanted
        running: root.active && Config.d.clipHistory && !again.running
        // The helper says where the index is once it exists. Looking for it earlier fails, and a file that was not there is never
        // watched: after each sign-in the history stayed empty (found by starting the first 0.7 preview image).
        onStarted: root.dir = ""
        stdout: SplitParser { onRead: l => { if (l.startsWith("ready ")) root.dir = l.slice(6) } }
        onExited: if (root.active && Config.d.clipHistory) again.restart()
    }
    onWantedChanged: again.restart()       // settings changed: stops, then starts with the new ones
    FileView {
        path: root.dir ? root.dir + "/index.tsv" : ""
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const r = []
            for (const l of text().split("\n")) {
                const c = l.split("\t"); if (c.length < 6) continue
                r.push({ id: c[0], kind: c[1], pinned: c[2] === "1", size: +c[3], time: new Date(c[4] * 1000), text: c[5], files: c[1] === "files" ? c[5].split("|").map(f => { try { return decodeURIComponent(f) } catch (e) { return f } }) : [] })
            }
            root.all = r.filter(e => e.pinned).concat(r.filter(e => !e.pinned))
        }
        onLoadFailed: root.all = []
    }
    function find(q) { const l = q.trim().toLowerCase(); return l ? all.filter(e => (e.text + " " + e.kind).toLowerCase().includes(l) || e.files.some(f => f.toLowerCase().includes(l))) : all }
}
