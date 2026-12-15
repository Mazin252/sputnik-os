pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Download Station client. Talks JSON-RPC to aria2, which runs only while there is something to download.
Singleton {
    id: root
    property int watchers: 0
    property var list: []          // { gid, name, status, progress, line, size, done, speed, dir, path, uri, error }
    property bool running: false
    property string port: ""
    property string secret: ""
    readonly property string stateFile: Quickshell.env("XDG_RUNTIME_DIR") + "/sputnik-download"
    FileView {
        id: st
        path: root.stateFile
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { const p = text().trim().split(" "); root.port = p[0] ?? ""; root.secret = p[1] ?? ""; root.running = p.length > 1 && p[1] !== "" ; if (root.running) root.poll() }
        onLoadFailed: root.running = false
    }
    Timer { interval: 1500; repeat: true; running: root.watchers > 0 && !root.running; onTriggered: st.reload() }
    Timer { interval: 1000; repeat: true; running: root.running && root.watchers > 0; triggeredOnStart: true; onTriggered: root.poll() }
    function rpc(method, params, ok, fail) {
        const x = new XMLHttpRequest()
        x.onreadystatechange = () => { if (x.readyState !== 4) return; if (x.status === 200) { const j = JSON.parse(x.responseText); if (j.error) { if (fail) fail(j.error.message) } else if (ok) ok(j.result) } else { let m = "not running"; try { m = JSON.parse(x.responseText).error.message } catch (e) { root.running = false } if (fail) fail(m) } }
        x.open("POST", "http://127.0.0.1:" + port + "/jsonrpc"); x.setRequestHeader("Content-Type", "application/json")
        x.send(JSON.stringify({ jsonrpc: "2.0", id: "s", method: "aria2." + method, params: ["token:" + secret, ...params] }))
    }
    function eta(s) { return s > 3600 ? Math.floor(s / 3600) + " h " + Math.floor(s % 3600 / 60) + qsTr(" min") : s > 60 ? Math.floor(s / 60) + qsTr(" min") : Math.ceil(s) + " s" }
    function map(d) {
        const size = +d.totalLength, done = +d.completedLength, sp = +d.downloadSpeed, f = d.files?.[0]
        const name = (f?.path || f?.uris?.[0]?.uri || "").split("/").pop().split("?")[0] || qsTr("Download")
        const part = size ? qsTr("%1 of %2").arg(Sys.bytes(done)).arg(Sys.bytes(size)) : Sys.bytes(done)
        const line = d.status === "complete" ? qsTr("Done") + " · " + Sys.bytes(size) : d.status === "error" ? (d.errorMessage || qsTr("Failed")) : d.status === "paused" ? qsTr("Paused") + " · " + part : d.status === "waiting" ? qsTr("Waiting") : part + " · " + Sys.bytes(sp) + "/s" + (size && sp ? " · " + qsTr("%1 left").arg(eta((size - done) / sp)) : "")
        return { gid: d.gid, name: name, status: d.status, progress: size ? done / size : 0, line: line, size: size, done: done, speed: sp, dir: d.dir, path: f?.path ?? "", uri: f?.uris?.[0]?.uri ?? "", error: d.errorMessage ?? "" }
    }
    function poll() {
        const keys = ["gid", "status", "totalLength", "completedLength", "downloadSpeed", "files", "dir", "errorMessage"]
        rpc("tellActive", [keys], a => rpc("tellWaiting", [0, 50, keys], w => rpc("tellStopped", [-1, 50, keys], s => list = [...a, ...w, ...s].map(map))))
    }
    signal added()
    property var _queue: []
    function add(uri, dir, checksum, cb) {
        const o = { dir: dir || Config.home + "/Downloads" }; if (checksum) o.checksum = "sha-256=" + checksum.trim().toLowerCase()
        const go = () => rpc("addUri", [[uri.trim()], o], () => { poll(); added(); if (cb) cb("") }, e => { if (cb) cb(e) })
        if (running) return go()
        _queue.push(go); start.running = true
    }
    Process { id: start; command: ["/usr/lib/sputnik/download-daemon"]; onExited: { st.reload(); later.restart() } }
    Timer { id: later; interval: 250; repeat: true; property int tries: 0; onTriggered: { st.reload(); if (root.running || ++tries > 20) { stop(); tries = 0; const q = root._queue; root._queue = []; for (const f of q) f() } } }
    readonly property int active: list.filter(d => d.status === "active").length
    readonly property real speed: list.reduce((s, d) => s + (d.status === "active" ? d.speed : 0), 0)
    readonly property var kinds: [["doc", /\.(pdf|docx?|odt|txt|md|epub|xlsx?|pptx?|csv)$/i], ["image", /\.(png|jpe?g|webp|gif|svg|bmp|tiff?)$/i], ["media", /\.(mp[34]|mkv|webm|ogg|flac|wav|avi|mov|m4a|opus)$/i], ["archive", /\.(zip|7z|rar|tar|gz|xz|zst|bz2|tgz)$/i], ["program", /\.(iso|img|exe|msi|deb|rpm|appimage|run|sh|zst|apk)$/i]]
    function kind(n) { return (kinds.find(k => k[1].test(n)) ?? ["other"])[0] }
    onRunningChanged: if (running) rpc("changeGlobalOption", [{ "max-concurrent-downloads": String(parallel) }])
    property int parallel: Config.d.downloadsAtOnce
    onParallelChanged: if (running) rpc("changeGlobalOption", [{ "max-concurrent-downloads": String(parallel) }])
    // what finished stays in the history after the engine has stopped
    onListChanged: {
        const h = Local.d.downloads, add = list.filter(d => (d.status === "complete" || d.status === "error") && !h.some(x => x.gid === d.gid)).map(d => ({ gid: d.gid, name: d.name, size: d.size, path: d.path, dir: d.dir, uri: d.uri, ok: d.status === "complete", error: d.error, at: Date.now() }))
        if (add.length) Local.d.downloads = [...add, ...h].slice(0, 100)
    }
    function toggle(d) { rpc(d.status === "paused" ? "unpause" : "pause", [d.gid], poll) }
    function retry(d) { rpc("removeDownloadResult", [d.gid]); add(d.uri, d.dir) }
    function remove(d) { if (d.status === "active" || d.status === "waiting" || d.status === "paused") rpc("forceRemove", [d.gid], () => Qt.callLater(poll)); else rpc("removeDownloadResult", [d.gid], poll) }
    function purge() { rpc("purgeDownloadResult", [], poll) }
}
