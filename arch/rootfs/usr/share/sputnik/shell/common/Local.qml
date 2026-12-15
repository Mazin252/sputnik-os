pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The user's own small data: notes, tasks, habits, shelf, constellations. Plain JSON in ~/.local/share/sputnik/desktop.json
Singleton {
    id: root
    property alias d: adapter
    FileView {
        id: file
        path: Config.dataDir + "/desktop.json"
        blockLoading: true; watchChanges: true; printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: save.restart()
        JsonAdapter {
            id: adapter
            property string notes: ""
            property bool notesPinned: false
            property var tasks: []           // [{t, done}]
            property var habits: [{ name: qsTr("Water"), unit: "glasses", goal: 8, icon: "water_drop" }]
            property var habitLog: ({})      // { "2026-12-11": { "Water": 3 } }
            property var shelf: []           // file paths
            property var constellations: []  // [{id, name, nodes: [{kind, label, value, x, y}]}]
            property var downloads: []       // history, newest first
            property var scenes: []          // user scenes
            property string cardImage: "/usr/share/wallpapers/sputnik/card-orbit.jpg"
        }
    }
    Timer { id: save; interval: 400; onTriggered: file.writeAdapter() }
    function addTask(t) { if (t.trim()) d.tasks = [...d.tasks, { t: t.trim(), done: false }] }
    function toggleTask(i) { d.tasks = d.tasks.map((x, k) => k === i ? { t: x.t, done: !x.done } : x) }
    function delTask(i) { d.tasks = d.tasks.filter((x, k) => k !== i) }
    readonly property string today: Qt.formatDate(Time.now, "yyyy-MM-dd")
    function habit(name) { return (d.habitLog[today] ?? {})[name] ?? 0 }
    function bump(name, n) {
        const log = Object.assign({}, d.habitLog), day = Object.assign({}, log[today] ?? {})
        day[name] = Math.max(0, (day[name] ?? 0) + n); log[today] = day
        for (const k of Object.keys(log).sort().slice(0, -90)) delete log[k]
        d.habitLog = log
    }
    function shelfAdd(urls) { const s = [...d.shelf]; for (const u of urls) { const p = decodeURIComponent(String(u).replace("file://", "")); if (p && !s.includes(p)) s.push(p) } d.shelf = s }
    function shelfRemove(p) { d.shelf = d.shelf.filter(x => x !== p) }
}
