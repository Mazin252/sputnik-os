pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// Window and workspace state from Hyprland's own IPC.
Singleton {
    id: root
    readonly property string hidden: "special:minimized"
    readonly property var windows: Hyprland.toplevels.values
    readonly property var active: Hyprland.activeToplevel
    readonly property string monitorName: Hyprland.focusedMonitor?.name ?? ""
    readonly property int workspace: Hyprland.focusedWorkspace?.id ?? 1
    readonly property var workspaces: [...Hyprland.workspaces.values].filter(w => w.id > 0).sort((a, b) => a.id - b.id)
    readonly property bool fullscreen: (Hyprland.focusedWorkspace?.hasFullscreen ?? false) && (active?.lastIpcObject?.fullscreen ?? 0) >= 2
    // is a maximised (or full screen) window on the workspace this screen shows?
    function filled(name) { const id = Hyprland.monitors.values.find(m => m.name === name)?.activeWorkspace?.id; return Config.d.maxFull && id !== undefined && windows.some(t => t.workspace?.id === id && (t.lastIpcObject?.fullscreen ?? 0) > 0) }
    // Sputnik's plain programs have no buttons of their own: they are in the top bar, and that is away behind a maximised window
    readonly property var plainOnes: /^(thunar|xfce4-terminal|(org\.xfce\.)?mousepad|(org\.xfce\.)?ristretto|galculator|xarchiver)$/i
    function filledPlain(name) { const id = Hyprland.monitors.values.find(m => m.name === name)?.activeWorkspace?.id; return windows.find(t => t.workspace?.id === id && (t.lastIpcObject?.fullscreen ?? 0) === 1 && plainOnes.test(cls(t))) ?? null }
    readonly property int wsCount: Math.max(Config.d.workspaces, ...workspaces.filter(w => w.id <= 9).map(w => w.id))
    function addWorkspace() { if (wsCount >= 9) return; Config.d.workspaces = wsCount + 1; go(wsCount) }
    function removeWorkspace(k) {
        const n = wsCount; if (n < 2) return
        lua(`Sputnik.remove_workspace(${k}, ${n})`)
        const shift = m => { const r = {}; for (const i of Object.keys(m)) { const x = +i; if (x < k) r[i] = m[i]; else if (x > k) r[String(x - 1)] = m[i] } return r }
        Config.d.workspaceNames = shift(Config.d.workspaceNames); Config.d.wsWidgets = shift(Config.d.wsWidgets); Config.d.workspaces = n - 1
    }
    function cls(t) { return t?.wayland?.appId || t?.lastIpcObject?.class || "" }
    function isHidden(t) { return (t.workspace?.name ?? "") === hidden }
    function addr(t) { return t.address.startsWith("0x") ? t.address : "0x" + t.address }
    // Commands go straight to the compositor's socket (~2 ms). Starting hyprctl for every click took ~100 ms on slow machines.
    property var queue: []
    function lua(code) { queue = [...queue, code]; pump() }
    Timer { id: again; interval: 1; onTriggered: root.pump() }
    function pump() { if (queue.length && !link.connected) link.connected = true }
    Timer { interval: 400; running: root.queue.length > 0; onTriggered: root.pump() }      // safety net
    Socket {
        id: link
        property string now: ""
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/.socket.sock"
        onConnectionStateChanged: {
            if (connected) { now = root.queue.shift() ?? ""; root.queueChanged(); if (now) { write("eval " + now); flush() } }
            else { now = ""; again.restart() }
        }
        // Never touch `connected` in here: Quickshell is in the middle of taking the socket down, and closing it a second time
        // crashes the whole program. Only a command that could not be sent at all goes through hyprctl instead.
        onError: if (!connected && now === "" && root.queue.length) { const c = root.queue.shift(); Quickshell.execDetached(["hyprctl", "eval", c]) }
    }
    function focus(t) { lua(`Sputnik.focus("${addr(t)}")`) }
    function minimize(t) { lua(`Sputnik.minimize(hl.get_window("address:${addr(t)}"))`) }
    function maximize(t) { lua(`hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = "address:${addr(t)}" }))`) }
    function close(t) { lua(`hl.dispatch(hl.dsp.window.close({ window = "address:${addr(t)}" }))`) }
    function go(id) { lua(`hl.dispatch(hl.dsp.focus({ workspace = ${id} }))`) }
    function moveTo(t, id) { lua(`hl.dispatch(hl.dsp.window.move({ window = "address:${addr(t)}", workspace = ${id}, follow = false }))`) }
    function exit() { lua("hl.dispatch(hl.dsp.exit())") }
    function setTiling(on) { lua(`Sputnik.set_tiling(${on ? "true" : "false"})`) }
    function fullscreen(t) { lua(`Sputnik.fullscreen(hl.get_window("address:${addr(t)}"))`) }
    property bool kbArabic: false
    // sent by sputnik.lua: the Alt + Tab list, and the place a dragged window would snap to
    property var tabList: []
    property int tabAt: 1
    property var snapZone: null
    function told(m) {
        const a = m.split(";")
        if (a[0] === "switch-show") { tabAt = +a[1]; tabList = a.slice(2) } else if (a[0] === "switch-at") tabAt = +a[1]; else if (a[0] === "switch-hide") tabList = []
        else if (a[0] === "snap-show") snapZone = { mon: a[1], x: +a[2], y: +a[3], w: +a[4], h: +a[5] }; else if (a[0] === "snap-hide") snapZone = null
    }
    readonly property int inWorkspace: windows.filter(t => t.workspace?.id === workspace).length
    function wsName(id) { return Config.d.workspaceNames[String(id)] || String(id) }
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            // keyboard layout (Alt + Shift): "keyboard,Arabic" / "keyboard,English (US)"
            if (e.name === "custom") { if (e.data.startsWith("sputnik:")) root.told(e.data.slice(8)); return }
            if (e.name === "activelayout") { const l = e.data.slice(e.data.indexOf(",") + 1); root.kbArabic = /^Arabic/.test(l); return }
            if (["openwindow", "closewindow", "movewindowv2", "movewindow", "changefloatingmode", "fullscreen"].includes(e.name)) refresh.restart()
        }
    }
    Timer { id: refresh; interval: 60; onTriggered: { Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces() } }
    Component.onCompleted: refresh.restart()
}
