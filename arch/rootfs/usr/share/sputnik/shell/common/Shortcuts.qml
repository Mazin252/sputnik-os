pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Keyboard shortcuts. hypr/keys.lua is the one list (the compositor binds it); the user's changes are in Config.d.keys.
Singleton {
    id: root
    property var list: []                  // [{ id, def, group, name }]
    readonly property var groups: [["desktop", qsTr("Desktop")], ["apps", qsTr("Programs")], ["windows", qsTr("Windows")], ["workspaces", qsTr("Workspaces")], ["capture", qsTr("Screenshots and recording")]]
    function keys(k) { return Config.d.keys[k.id] ?? k.def }
    function of(id) { const k = list.find(x => x.id === id); return k ? nice(keys(k)) : "" }
    function set(k, combo) { const m = Object.assign({}, Config.d.keys); if (combo === k.def) delete m[k.id]; else m[k.id] = combo; Config.d.keys = m }
    function norm(c) { return c.toUpperCase().split("+").map(x => x.trim()).sort().join("+") }
    function clash(k, combo) { return combo ? list.find(x => x.id !== k.id && keys(x) && norm(keys(x)) === norm(combo)) ?? null : null }
    readonly property var names: ({ SUPER_L: "", space: qsTr("Space bar"), Return: "Enter", left: "←", right: "→", up: "↑", down: "↓", Escape: "Esc", SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift" })
    function nice(c) { return c.split("+").map(x => x.trim()).map(x => names[x] ?? x).filter(x => x).join(" + ") }
    // physical key (xkb code) -> name in the English layout, so that shortcuts can be recorded with the Arabic keyboard on
    readonly property var codes: {
        const m = { 9: "Escape", 23: "Tab", 36: "Return", 65: "space", 22: "BackSpace", 119: "Delete", 118: "Insert", 110: "Home", 115: "End", 112: "Prior", 117: "Next", 111: "up", 116: "down", 113: "left", 114: "right", 107: "Print", 49: "grave", 20: "minus", 21: "equal", 34: "bracketleft", 35: "bracketright", 47: "semicolon", 48: "apostrophe", 51: "backslash", 59: "comma", 60: "period", 61: "slash", 95: "F11", 96: "F12" }
        "1234567890".split("").forEach((c, i) => m[10 + i] = c); "QWERTYUIOP".split("").forEach((c, i) => m[24 + i] = c)
        "ASDFGHJKL".split("").forEach((c, i) => m[38 + i] = c); "ZXCVBNM".split("").forEach((c, i) => m[52 + i] = c)
        for (let i = 1; i <= 10; i++) m[66 + i] = "F" + i
        return m
    }
    // "" while only modifiers are down, null for keys that cannot be a shortcut on their own
    function read(e) {
        const k = codes[e.nativeScanCode]; if (!k) return ""
        const mods = []; if (e.modifiers & Qt.MetaModifier) mods.push("SUPER"); if (e.modifiers & Qt.ControlModifier) mods.push("CTRL"); if (e.modifiers & Qt.AltModifier) mods.push("ALT"); if (e.modifiers & Qt.ShiftModifier) mods.push("SHIFT")
        if (!/^(F\d+|Print)$/.test(k) && !mods.some(m => m !== "SHIFT")) return null
        return [...mods, k].join(" + ")
    }
    function capture(on) { Hypr.lua(`hl.dispatch(hl.dsp.submap("${on ? "sputnik-capture" : "reset"}"))`) }
    FileView {
        path: Quickshell.shellPath("../hypr/keys.lua"); blockLoading: true
        onLoaded: {
            const r = [], re = /^\s*\{\s*"([^"]+)",\s*"([^"]*)",\s*"([^"]+)",\s*"([^"]+)"\s*\}/
            for (const l of text().split("\n")) { const m = re.exec(l); if (m) r.push({ id: m[1], def: m[2], group: m[3], name: qsTr(m[4]) }) }
            root.list = r
        }
    }
}
