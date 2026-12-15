pragma Singleton
import Quickshell
import QtQuick

// Widget catalogue and layouts. Positions are in 1920x1080 design pixels; side "r" widgets stick to the right edge.
Singleton {
    id: root
    readonly property var catalog: [
        { type: "clock-analog", name: qsTr("Analog clock"), icon: "schedule", w: 210, h: 210 },
        { type: "clock-digital", name: qsTr("Digital clock"), icon: "timer", w: 440, h: 170 },
        { type: "date", name: qsTr("Date"), icon: "today", w: 212, h: 210 },
        { type: "calendar", name: qsTr("Calendar"), icon: "calendar_month", w: 440, h: 310 },
        { type: "weather", name: qsTr("Weather"), icon: "partly_cloudy_day", w: 440, h: 142 },
        { type: "media", name: qsTr("Media"), icon: "music_note", w: 430, h: 246 },
        { type: "stats", name: qsTr("System statistics"), icon: "speed", w: 440, h: 186 },
        { type: "storage", name: qsTr("Storage"), icon: "hard_drive", w: 440, h: 124 },
        { type: "notes", name: qsTr("Quick notes"), icon: "edit", w: 430, h: 230 },
        { type: "tasks", name: qsTr("Tasks"), icon: "check_box", w: 430, h: 240 },
        { type: "image", name: qsTr("Image card"), icon: "image", w: 430, h: 220 },
        { type: "habits", name: qsTr("Habits"), icon: "water_drop", w: 430, h: 150 },
        { type: "workspaces", name: qsTr("Workspaces"), icon: "workspaces", w: 440, h: 150 },
        { type: "downloads", name: qsTr("Downloads"), icon: "download", w: 430, h: 170 },
        { type: "cpu", name: qsTr("Processor"), icon: "memory", w: 212, h: 186 },
        { type: "ram", name: qsTr("Memory"), icon: "memory_alt", w: 212, h: 186 },
        { type: "gpu", name: qsTr("Graphics"), icon: "developer_board", w: 212, h: 186 },
        { type: "network", name: qsTr("Network"), icon: "lan", w: 440, h: 168 },
        { type: "battery", name: qsTr("Battery"), icon: "battery_5_bar", w: 212, h: 186 },
        { type: "world-clock", name: qsTr("World clock"), icon: "public", w: 440, h: 190 },
        { type: "apps", name: qsTr("Favorite apps"), icon: "apps", w: 430, h: 124 } ]
    readonly property var kinds: [["all", qsTr("All")], ["time", qsTr("Time")], ["system", qsTr("System")], ["day", qsTr("Everyday")]]
    readonly property var kindOf: ({ "clock-analog": "time", "clock-digital": "time", date: "time", calendar: "time", "world-clock": "time", weather: "day", media: "day", notes: "day", tasks: "day", image: "day", habits: "day", apps: "day", stats: "system", storage: "system", workspaces: "system", downloads: "system", cpu: "system", ram: "system", gpu: "system", network: "system", battery: "system" })
    function meta(t) { return catalog.find(c => c.type === t) }
    readonly property var defaults: [
        { id: "w1", type: "clock-analog", side: "l", x: 40, y: 92, w: 210, h: 210 },
        { id: "w2", type: "date", side: "l", x: 268, y: 92, w: 212, h: 210 },
        { id: "w3", type: "weather", side: "l", x: 40, y: 320, w: 440, h: 142 },
        { id: "w4", type: "stats", side: "l", x: 40, y: 480, w: 440, h: 186 },
        { id: "w5", type: "storage", side: "l", x: 40, y: 684, w: 440, h: 124 },
        { id: "w6", type: "media", side: "r", x: 40, y: 92, w: 430, h: 246 },
        { id: "w7", type: "image", side: "r", x: 40, y: 356, w: 430, h: 220 },
        { id: "w8", type: "tasks", side: "r", x: 40, y: 594, w: 430, h: 240 } ]
    readonly property var layouts: [
        { id: "orbit", name: qsTr("Orbit"), list: ["clock-analog", "date", "weather", "stats", "storage", "media", "image", "tasks"] },
        { id: "calm", name: qsTr("Calm"), list: ["clock-digital", "weather", "media"] },
        { id: "work", name: qsTr("Work"), list: ["clock-analog", "date", "calendar", "stats", "tasks", "notes", "downloads"] },
        { id: "empty", name: qsTr("Empty"), list: [] } ]
    function arrange(types) {
        if (types.join() === layouts[0].list.join()) return defaults
        const out = [], y = [92, 92]
        const pair = types.includes("clock-analog") && types.includes("date")
        types.forEach((t, i) => {
            const m = meta(t); if (!m) return
            if (pair && t === "date") { out.push({ id: "a" + i, type: t, side: "l", x: 268, y: 92, w: 212, h: 210 }); return }
            let c = pair && t === "clock-analog" ? 0 : y[0] <= y[1] ? 0 : 1
            if (y[c] + m.h > 960) c = 1 - c
            out.push({ id: "a" + i, type: t, side: c ? "r" : "l", x: 40, y: y[c], w: m.w, h: m.h }); y[c] += m.h + 18
        })
        return out
    }
    // One layout for all workspaces, or one for each (a workspace without its own shows the common one until it is changed).
    readonly property string ws: String(Hypr.workspace)
    readonly property var common: Config.d.widgetsVersion === 0 ? defaults : Config.d.widgets
    readonly property var current: Config.d.widgetsPerWs ? Config.d.wsWidgets[ws] ?? common : common
    function commit(list) {
        if (Config.d.widgetsPerWs) { const m = Object.assign({}, Config.d.wsWidgets); m[ws] = list; Config.d.wsWidgets = m; return }
        Config.d.widgetsVersion = 1; Config.d.widgets = list
    }
    function update(id, patch) { commit(current.map(w => w.id === id ? Object.assign({}, w, patch) : w)) }
    function remove(id) { commit(current.filter(w => w.id !== id)) }
    // a free place: down the left side, then the right, then towards the middle
    function place(w, h) {
        const hit = (s, x, y) => current.some(o => { const ox = o.side === s ? o.x : 1920 - o.x - o.w; return x < ox + o.w + 10 && x + w + 10 > ox && y < o.y + o.h + 10 && y + h + 10 > o.y })
        for (const x of [40, 498, 268]) for (const s of ["l", "r"]) for (let y = 92; y + h <= 968; y += 18) if (!hit(s, x, y)) return { side: s, x: x, y: y }
        return { side: "l", x: 740, y: 300 }
    }
    function add(type) { const m = meta(type), p = place(m.w, m.h); commit([...current, { id: "n" + Date.now(), type: type, side: p.side, x: p.x, y: p.y, w: m.w, h: m.h }]) }
    function reset() { if (Config.d.widgetsPerWs) { const m = Object.assign({}, Config.d.wsWidgets); delete m[ws]; Config.d.wsWidgets = m; return } Config.d.widgetsVersion = 0; Config.d.widgets = [] }
}
