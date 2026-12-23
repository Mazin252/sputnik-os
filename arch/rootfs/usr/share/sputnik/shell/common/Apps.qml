pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Installed applications (freedesktop desktop entries; Quickshell watches the directories, nothing is rescanned on open).
Singleton {
    id: root
    readonly property var all: [...DesktopEntries.applications.values].filter(a => !a.noDisplay && !hidden.includes(a.id)).sort((a, b) => title(a).localeCompare(title(b)))
    readonly property var hidden: ["avahi-discover", "bssh", "bvnc", "foot", "footclient", "foot-server", "xfce4-terminal-settings", "qv4l2", "qvidcap", "xfce4-about", "thunar-settings", "thunar-bulk-rename", "thunar-volman-settings", "lstopo", "hyprland-welcome", "uuctl", "org.quickshell"]
    readonly property var groups: [
        { id: "all", name: qsTr("All Apps"), icon: "grid_view" }, { id: "favorites", name: qsTr("Favorites"), icon: "favorite" }, { id: "recent", name: qsTr("Recent"), icon: "history" },
        { id: "dev", name: qsTr("Develop"), icon: "code", cats: ["Development", "TerminalEmulator"] }, { id: "net", name: qsTr("Internet"), icon: "language", cats: ["Network", "WebBrowser"] },
        { id: "media", name: qsTr("Media"), icon: "play_circle", cats: ["AudioVideo", "Audio", "Video", "Graphics"] }, { id: "util", name: qsTr("Utilities"), icon: "layers", cats: ["Utility", "Office", "Education"] },
        { id: "system", name: qsTr("System"), icon: "settings", cats: ["System", "Settings"] } ]
    // ---- the launchpad's first page: folders and programs in the chosen order
    readonly property var arranged: {
        const inside = {}, f = []
        for (const x of Config.d.appFolders) { const l = x.apps.map(i => all.find(a => a.id === i)).filter(a => a); if (l.length) f.push({ folder: true, id: x.id, name: x.name, apps: l }); for (const a of l) inside[a.id] = true }
        const l = [...f, ...all.filter(a => !inside[a.id])]
        const pos = (arr, i) => { const k = arr.indexOf(i); return k < 0 ? 9999 : k }
        if (Config.d.appSort === "recent") return l.map((x, i) => [x, i, x.folder ? Math.min(...x.apps.map(a => pos(Config.d.recents, a.id))) : pos(Config.d.recents, x.id)]).sort((a, b) => a[2] - b[2] || a[1] - b[1]).map(x => x[0])
        if (Config.d.appSort === "custom") return l.map((x, i) => [x, i, pos(Config.d.appOrder, x.id)]).sort((a, b) => a[2] - b[2] || a[1] - b[1]).map(x => x[0])
        return l
    }
    function setFolders(l) { Config.d.appFolders = l.filter(f => f.apps.length > 1) }        // one program alone is no folder
    function makeFolder(a, b) {
        const g = groups.find(g => g.cats && [a, b].every(x => (x.categories ?? []).some(c => g.cats.includes(c))))
        const id = "folder-" + Date.now(); setFolders([...Config.d.appFolders, { id: id, name: g ? g.name : qsTr("Folder"), apps: [a.id, b.id] }])
        if (Config.d.appSort === "custom") Config.d.appOrder = Config.d.appOrder.map(x => x === a.id ? id : x).filter(x => x !== b.id)
        return id
    }
    function toFolder(id, a) { setFolders(Config.d.appFolders.map(f => f.id === id ? Object.assign({}, f, { apps: [...f.apps.filter(x => x !== a.id), a.id] }) : f)) }
    function fromFolder(id, a) { setFolders(Config.d.appFolders.map(f => f.id === id ? Object.assign({}, f, { apps: f.apps.filter(x => x !== a.id) }) : f)) }
    function renameFolder(id, name) { if (name.trim()) Config.d.appFolders = Config.d.appFolders.map(f => f.id === id ? Object.assign({}, f, { name: name.trim() }) : f) }
    function ungroup(id) { Config.d.appFolders = Config.d.appFolders.filter(f => f.id !== id) }
    function reorder(item, before) { const ids = arranged.map(x => x.id).filter(x => x !== item.id), i = before ? ids.indexOf(before.id) : -1; ids.splice(i < 0 ? ids.length : i, 0, item.id); Config.d.appOrder = ids; Config.d.appSort = "custom" }
    function inGroup(id) {
        if (id === "all") return all
        if (id === "favorites") return Config.d.favorites.map(f => byId(f)).filter(a => a)
        if (id === "recent") return Config.d.recents.map(f => byId(f)).filter(a => a)
        const g = groups.find(x => x.id === id); return all.filter(a => (a.categories ?? []).some(c => g.cats.includes(c)))
    }
    // "foot" was the terminal up to 0.6: docks and favourites saved then still name it
    function byId(id) { all; if (id === "foot") id = "xfce4-terminal"; return id ? (DesktopEntries.byId(id) ?? null) : null }
    readonly property var alias: ({ "org.sputnik.settings": "sputnik-settings", "org.sputnik.mission": "sputnik-mission", "org.sputnik.downloads": "sputnik-downloads", "org.sputnik.software": "sputnik-software", "org.sputnik.welcome": "sputnik-welcome", "org.sputnik.installer": "sputnik-installer", "org.sputnik.constellations": "sputnik-constellations", "org.sputnik.reality": "sputnik-reality", "org.xfce.thunar": "thunar", "mousepad": "org.xfce.mousepad", "ristretto": "org.xfce.ristretto" })
    function forClass(cls) {
        if (!cls) return null
        return byId(alias[cls.toLowerCase()] ?? "") ?? byId(cls) ?? byId(cls.toLowerCase()) ?? DesktopEntries.heuristicLookup(cls)
    }
    // plain names for the bundled programs (search still finds the original name)
    readonly property var plain: ({ "thunar": qsTr("Files"), "xfce4-terminal": qsTr("Terminal"), "org.xfce.mousepad": qsTr("Text Editor"), "org.xfce.ristretto": qsTr("Images"), "mpv": qsTr("Media Player"), "galculator": qsTr("Calculator"), "xarchiver": qsTr("Archiver"), "firefox": qsTr("Browser"),
        "sputnik-settings": qsTr("Control Center"), "sputnik-mission": qsTr("Mission Control"), "sputnik-downloads": qsTr("Download Station"), "sputnik-software": qsTr("App Store"), "sputnik-constellations": qsTr("Constellations"), "sputnik-reality": qsTr("Parallel Reality"), "sputnik-installer": qsTr("Install Sputnik OS"), "sputnik-welcome": qsTr("Welcome") })
    readonly property var english: ({ "sputnik-software": "app store software", "sputnik-settings": "control center settings personalization", "thunar": "files", "xfce4-terminal": "terminal", "firefox": "browser", "org.xfce.mousepad": "text editor", "org.xfce.ristretto": "images" })
    function title(a) { return a ? (plain[a.id] ?? a.name) : "" }
    function icon(a) { return a ? iconFor(a.icon) : "" }
    // Sputnik icon styles: read directly, so that a change shows at once everywhere
    property var styled: ({})
    FileView { path: /^Sputnik/.test(Config.d.iconTheme) ? "/usr/share/icons/" + Config.d.iconTheme + "/names" : ""; blockLoading: true; printErrors: false
        onLoaded: { const m = {}; for (const l of text().split("\n")) { const i = l.indexOf("/"); if (i > 0 && !m[l.slice(i + 1)]) m[l.slice(i + 1)] = l + ".svg" } root.styled = m }
        onLoadFailed: root.styled = ({}) }
    // Icon folders are only read at sign-in. A program installed since then has the picture the App Store shows.
    property var shop: ({})
    FileView { path: "/usr/share/sputnik/store/apps.json"; printErrors: false
        onLoaded: { const m = {}; try { for (const a of JSON.parse(text()).apps) if (a.icon !== "-") m[a.desk] = m[a.icon] = "file://" + Config.cacheDir + "/store/" + a.icon + ".png" } catch (e) { console.warn("apps.json", e) } root.shop = m } }
    function iconFor(name) {
        if (!name) return ""
        if (name.startsWith("/")) return "file://" + name
        if (name.startsWith("file:") || name.startsWith("image:")) return name
        if (styled[name]) return "file:///usr/share/icons/" + Config.d.iconTheme + "/scalable/" + styled[name]
        return Quickshell.iconPath(name, true) || shop[name] || Quickshell.iconPath("application-x-executable", true)
    }
    function search(q) {
        q = q.trim().toLowerCase(); if (!q) return []
        const r = []
        for (const a of all) {
            const n = title(a).toLowerCase(), o = (a.name + " " + (english[a.id] ?? "")).toLowerCase(); let s = 0
            if (n === q) s = 100; else if (n.startsWith(q)) s = 80; else if (n.split(/\s+/).some(w => w.startsWith(q))) s = 60; else if (n.includes(q)) s = 40
            else if ((a.genericName ?? "").toLowerCase().includes(q) || o.includes(q) || (a.keywords ?? []).some(k => k.toLowerCase().startsWith(q))) s = 25
            else if ((a.comment ?? "").toLowerCase().includes(q)) s = 10
            if (s) r.push({ a: a, s: s + (Config.d.recents.includes(a.id) ? 5 : 0) })
        }
        return r.sort((x, y) => y.s - x.s).map(x => x.a)
    }
    signal launched(string id)
    function launch(a) {
        if (!a) return
        Config.d.recents = [a.id, ...Config.d.recents.filter(x => x !== a.id)].slice(0, 12)
        launched(a.id)
        const cmd = a.runInTerminal ? ["xfce4-terminal", "-x", ...a.command] : a.command
        Quickshell.execDetached({ command: cmd, workingDirectory: a.workingDirectory || Config.home, environment: envFor(cmd) })
    }
    function run(cmd) { Quickshell.execDetached({ command: cmd, workingDirectory: Config.home, environment: envFor(cmd) }) }
    // The terminal is always English, window and programs: a terminal cannot join Arabic letters or write right to left,
    // so Arabic program messages came out broken. (~/.bashrc does the same for terminals started some other way.)
    readonly property var english_env: ({ LANG: "en_US.UTF-8", LANGUAGE: "en", LC_MESSAGES: "en_US.UTF-8" })
    function envFor(cmd) { return cmd && cmd[0] === "xfce4-terminal" ? english_env : Lang.env }
}
