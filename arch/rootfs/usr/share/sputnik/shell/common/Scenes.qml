pragma Singleton
import Quickshell
import QtQuick

// Mission Scenes: a scene changes wallpaper, theme, widgets, dock and notifications together. Nothing is ever closed.
Singleton {
    id: root
    readonly property var builtin: [
        { id: "focus", name: qsTr("Focus"), icon: "target", theme: "minimal-dark", dnd: true, widgets: ["clock-digital", "tasks"], dock: ["thunar", "firefox", "org.xfce.mousepad"], note: qsTr("Quiet desktop, notifications off") },
        { id: "coding", name: qsTr("Coding"), icon: "code", theme: "deep-orbit", dnd: false, tiling: true, widgets: ["stats", "workspaces", "tasks"], dock: ["xfce4-terminal", "org.xfce.mousepad", "firefox", "thunar", "sputnik-reality"], note: qsTr("Tiled windows, terminal first") },
        { id: "research", name: qsTr("Research"), icon: "menu_book", theme: "arctic-glass", dnd: false, widgets: ["notes", "calendar", "downloads"], dock: ["firefox", "org.xfce.mousepad", "thunar", "sputnik-constellations"], note: qsTr("Browser, notes and files") },
        { id: "media", name: qsTr("Media"), icon: "play_circle", theme: "warm-dusk", dnd: true, widgets: ["media", "image"], dock: ["mpv", "org.xfce.ristretto", "firefox", "thunar"], note: qsTr("Music and video") },
        { id: "study", name: qsTr("Study"), icon: "school", theme: "frosted-silver", dnd: true, widgets: ["clock-analog", "tasks", "notes", "habits"], dock: ["firefox", "org.xfce.mousepad", "galculator", "thunar"], note: qsTr("Tasks, notes and a clock") },
        { id: "maintenance", name: qsTr("Maintenance"), icon: "build", theme: "midnight", dnd: false, widgets: ["stats", "storage", "downloads"], dock: ["sputnik-mission", "sputnik-software", "xfce4-terminal", "sputnik-settings"], note: qsTr("System tools") } ]
    readonly property var all: [...builtin, ...Local.d.scenes]
    readonly property var keys: ["theme", "wallpaper", "accent", "dnd", "tiling", "dockApps", "widgets", "widgetsVersion"]
    function snapshot() { const s = {}; for (const k of keys) s[k] = Config.d[k]; return s }
    property var before: null
    function apply(id) {
        const s = all.find(x => x.id === id); if (!s) return
        if (Config.d.scene === "") before = snapshot()
        if (s.state) { for (const k in s.state) Config.d[k] = s.state[k] }
        else { Theme.apply(s.theme); Config.d.dnd = s.dnd; Config.d.tiling = s.tiling ?? false; Config.d.dockApps = s.dock; Widgets.commit(Widgets.arrange(s.widgets)) }
        Hypr.setTiling(Config.d.tiling)
        Config.d.scene = id
    }
    function leave() { if (before) for (const k in before) Config.d[k] = before[k]; before = null; Config.d.scene = ""; Hypr.setTiling(Config.d.tiling) }
    function saveCurrent(name) { Local.d.scenes = [...Local.d.scenes, { id: "user-" + Date.now(), name: name, icon: "bookmark", note: qsTr("Saved by you"), state: snapshot() }] }
}
