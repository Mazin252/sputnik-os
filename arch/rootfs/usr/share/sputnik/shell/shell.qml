//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.common
import qs.ui
import qs.bar
import qs.dock
import qs.desktop
import qs.popups
import qs.lock

ShellRoot {
    Variants {
        model: Quickshell.screens
        Scope {
            required property var modelData
            Wallpaper { screen: modelData }
            Desktop { screen: modelData }
            Bar { screen: modelData }
            Dock { screen: modelData }
            Launchpad { screen: modelData; mon: modelData.name }
            Overview { screen: modelData; mon: modelData.name }
            Search { screen: modelData; mon: modelData.name }
            QuickSettings { screen: modelData; mon: modelData.name }
            NotificationCenter { screen: modelData; mon: modelData.name }
            CalendarPopup { screen: modelData; mon: modelData.name }
            PowerMenu { screen: modelData; mon: modelData.name }
            Wallpapers { screen: modelData; mon: modelData.name }
            Shelf { screen: modelData; mon: modelData.name }
            Clipboard { screen: modelData; mon: modelData.name }
            SnapLayouts { screen: modelData; mon: modelData.name }
            SnapPreview { screen: modelData; mon: modelData.name }
            Switcher { screen: modelData; mon: modelData.name }
            CtxMenu { screen: modelData }
        }
    }
    Toasts {}
    Osd {}
    PolkitDialog {}
    WifiDialog {}
    BtDialog {}
    Lock {}

    // Keyboard shortcuts reach the shell inside the compositor (hl.dsp.global), without starting a program for each key press.
    // A shortcut bound to the release of a key arrives as "released", all others as "pressed".
    component Key: GlobalShortcut { id: k; required property string panel; appid: "sputnik"; name: panel; description: panel; onPressed: Panels.toggle(panel) }
    GlobalShortcut { appid: "sputnik"; name: "launchpad"; description: "Launchpad"; onReleased: Panels.toggle("launchpad") }
    Key { panel: "search" } Key { panel: "quicksettings" } Key { panel: "notifications" } Key { panel: "overview" }
    Key { panel: "wallpapers" } Key { panel: "power" } Key { panel: "shelf" } Key { panel: "clipboard" } Key { panel: "snaplayouts" }
    GlobalShortcut { appid: "sputnik"; name: "record"; description: "Record the screen"; onPressed: Actions.record() }
    GlobalShortcut { appid: "sputnik"; name: "lock"; description: "Lock"; onPressed: LockState.locking = true }
    GlobalShortcut { appid: "sputnik"; name: "screenshot-full"; description: "Screenshot"; onPressed: Actions.screenshot("full") }
    GlobalShortcut { appid: "sputnik"; name: "screenshot-region"; description: "Screenshot of an area"; onPressed: Actions.screenshot("region") }
    GlobalShortcut { appid: "sputnik"; name: "media-toggle"; description: "Play or pause"; onPressed: Media.toggle() }
    GlobalShortcut { appid: "sputnik"; name: "media-next"; description: "Next"; onPressed: Media.next() }
    GlobalShortcut { appid: "sputnik"; name: "media-previous"; description: "Previous"; onPressed: Media.previous() }

    IpcHandler { target: "launchpad"; function toggle() { Panels.toggle("launchpad") } }
    IpcHandler { target: "search"; function toggle() { Panels.toggle("search") } function recent(): string { RecentFiles.load(); return RecentFiles.list.join("\n") } }
    IpcHandler { target: "quicksettings"; function toggle() { Panels.toggle("quicksettings") } }
    IpcHandler { target: "notifications"; function toggle() { Panels.toggle("notifications") } }
    IpcHandler { target: "overview"; function toggle() { Panels.toggle("overview") } }
    IpcHandler { target: "wallpapers"; function toggle() { Panels.toggle("wallpapers") } }
    IpcHandler { target: "power"; function toggle() { Panels.toggle("power") } }
    IpcHandler { target: "lock"; function lock() { LockState.locking = true } }
    IpcHandler { target: "media"; function toggle() { Media.toggle() } function next() { Media.next() } function previous() { Media.previous() } }
    IpcHandler { target: "screenshot"; function full() { Actions.screenshot("full") } function region() { Actions.screenshot("region") } }
    IpcHandler {
        target: "desktop"
        function edit() { Panels.editing = !Panels.editing }
        function stress(n: int) { for (let i = 0; i < n; i++) Hypr.lua("return " + i) }
        function widgets(on: bool) { Config.d.showWidgets = on }
        function panel(name: string) { Panels.toggle(name) }
        function close() { Panels.close(); Panels.context = null }
        function reset() { Widgets.reset() }
        function scene(id: string) { if (id === "none") Scenes.leave(); else Scenes.apply(id) }
        function scenes(): string { return Scenes.all.map(s => s.id + "\t" + s.name).join("\n") }
        function state(): string { return JSON.stringify({ panel: Panels.open, theme: Config.d.theme, wallpaper: Config.d.wallpaper, profile: Perf.profile, renderer: Perf.renderer, scene: Config.d.scene, windows: Hypr.windows.length, workspace: Hypr.workspace, shelf: Local.d.shelf.length }) }
    }
    IpcHandler {
        target: "theme"
        function list(): string { return Theme.themes.map(t => t.id + "\t" + t.name).join("\n") }
        function set(id: string): string { if (!Theme.themes.some(t => t.id === id)) return "unknown theme: " + id; Theme.apply(id); return "ok" }
        function wallpaper(path: string) { Config.d.wallpaper = path }
        function current(): string { return Config.d.theme }
    }
    IpcHandler {
        target: "wifi"
        function join(name: string): string { const n = Net.wifiNamed(name, -1); if (!n) return "not in reach"; WifiJoin.start(n, ""); return "ok" }
        function scan(on: bool) { Net.scan(on) }
        function cancel() { WifiJoin.cancel() }
        function state(): string { return JSON.stringify({ network: WifiJoin.ssid, phase: WifiJoin.phase, dialog: WifiJoin.dialog, step: WifiJoin.step, error: WifiJoin.error, connected: Net.wifiNet?.name ?? "" }) }
    }
    IpcHandler {
        target: "bluetooth"
        function list(): string { return Net.btDevices.map(d => d.address + "\t" + d.name + "\t" + (d.connected ? "connected" : d.paired ? "paired" : "new")).join("\n") }
        function search(on: bool) { Net.btBrowsing = on }
        function power(on: bool) { Net.setBt(on) }
        function join(address: string): string { const d = Net.btDevices.find(x => x.address === address); if (!d) return "not in reach"; BtJoin.start(d, ""); return "ok" }
        function cancel() { BtJoin.cancel() }
        function state(): string { return JSON.stringify({ adapter: Net.hasBt, on: Net.btOn, searching: Net.hasBt && Net.bt.discovering, device: BtJoin.name, phase: BtJoin.phase, dialog: BtJoin.dialog, code: BtJoin.code, error: BtJoin.error }) }
    }
    IpcHandler {
        target: "clipboard"
        function toggle() { Panels.toggle("clipboard") }
        function list(): string { return Clip.all.map(e => [e.id, e.kind, e.pinned ? "pinned" : "", e.text].join("\t")).join("\n") }
        function paste(id: string): string { const e = Clip.all.find(x => x.id === id); if (!e) return "unknown"; Clip.paste(e); return "ok" }
        function pin(id: string) { const e = Clip.all.find(x => x.id === id); if (e) Clip.pin(e) }
        function clear() { Clip.clear() }
    }
    IpcHandler { target: "keys"; function list(): string { return Shortcuts.list.map(k => [k.id, Shortcuts.keys(k), k.name].join("\t")).join("\n") }
        function set(id: string, combo: string): string { const k = Shortcuts.list.find(x => x.id === id); if (!k) return "unknown"; const c = Shortcuts.clash(k, combo); if (c) return "already used: " + c.id; Shortcuts.set(k, combo); return "ok" } }
    IpcHandler { target: "workspaces"; function add() { Hypr.addWorkspace() } function remove(n: int) { Hypr.removeWorkspace(n) } function count(): int { return Hypr.wsCount } }
    IpcHandler { target: "notify"; function state(): string { return JSON.stringify({ toasts: Notifs.toasts.length, history: Notifs.history.length, groups: Notifs.groups.map(g => [g.app, g.list.length]) }) } }
    IpcHandler { target: "frames"; function start() { FrameLog.start() } function report(): string { return FrameLog.report() } }
    IpcHandler { target: "shelf"; function add(path: string) { Local.shelfAdd([path]) } }

    // first start of a new account: the welcome window
    Timer { running: !Config.d.firstRunDone; interval: 2600; onTriggered: if (!Config.d.firstRunDone) Actions.app("welcome") }
    Component.onCompleted: { Perf.desktopShell = true; HyprSettings.enabled = true; Clip.active = true; Walls.active = true; Actions.night = true }
}
