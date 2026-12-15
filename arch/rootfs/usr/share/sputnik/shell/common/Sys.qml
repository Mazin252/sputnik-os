pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// One shared source of system numbers for the bar, every widget and Mission Control. Reads /proc directly; no helper process.
Singleton {
    id: root
    property int users: 0                      // how many visible things want live numbers
    readonly property int interval: Perf.plain ? 4000 : Perf.profile === "full" ? 2000 : 3000
    property real cpu: 0
    property real memTotal: 1
    property real memAvail: 0
    readonly property real memUsed: memTotal - memAvail
    readonly property real mem: memUsed / memTotal
    property real swapTotal: 0
    property real swapUsed: 0
    property real down: 0
    property real up: 0
    property var disks: []                     // [{dev, mount, size, used, avail}]
    readonly property var rootDisk: disks.find(d => d.mount === "/") ?? null
    readonly property var homeDisk: disks.find(d => d.mount === "/home") ?? rootDisk
    readonly property bool live: rootDisk?.dev === "airootfs"      // started from the USB stick: "/" is kept in memory
    property var cpuHist: []
    property var memHist: []
    property var downHist: []
    property var upHist: []
    // graphics processor: only what the driver really reports. `busy` is -1 when it reports nothing (virtual machines, some chips).
    property int gpuUsers: 0
    property var gpuFiles: null                // { name, busy, used, total, freq, max }: paths in /sys, "" when missing
    property real gpuBusy: -1
    property real gpuMem: 0
    property real gpuMemTotal: 0
    property real gpuMhz: 0
    property var gpuHist: []
    onGpuUsersChanged: if (gpuUsers > 0 && !gpuFiles) gpuFind.running = true
    Process {
        id: gpuFind
        command: ["sh", "-c", `for c in /sys/class/drm/card[0-9] /sys/class/drm/card[0-9][0-9]; do [ -e "$c/device/driver" ] || continue
            f() { [ -r "$1" ] && echo "$2=$1"; }; echo "name=$(basename "$(readlink -f "$c/device/driver")")"
            f "$c/device/gpu_busy_percent" busy; f "$c/device/mem_info_vram_used" used; f "$c/device/mem_info_vram_total" total
            f "$c/gt_cur_freq_mhz" freq; f "$c/gt_max_freq_mhz" max; [ -r "$c/device/gpu_busy_percent" ] && break; done`]
        stdout: StdioCollector { onStreamFinished: { const r = { name: "", busy: "", used: "", total: "", freq: "", max: "" }; for (const l of text.trim().split("\n")) { const i = l.indexOf("="); if (i > 0) r[l.slice(0, i)] = l.slice(i + 1) } root.gpuFiles = r } }
    }
    FileView { id: gBusy; path: root.gpuFiles?.busy ?? ""; blockLoading: true; preload: false; printErrors: false }
    FileView { id: gUsed; path: root.gpuFiles?.used ?? ""; blockLoading: true; preload: false; printErrors: false }
    FileView { id: gTotal; path: root.gpuFiles?.total ?? ""; blockLoading: true; preload: false; printErrors: false }
    FileView { id: gFreq; path: root.gpuFiles?.freq ?? ""; blockLoading: true; preload: false; printErrors: false }
    FileView { id: gMax; path: root.gpuFiles?.max ?? ""; blockLoading: true; preload: false; printErrors: false }
    function pollGpu() {
        const g = gpuFiles; if (!g) return
        const num = v => { v.reload(); const n = parseFloat(v.text()); return isNaN(n) ? 0 : n }
        if (g.used) { gpuMem = num(gUsed); gpuMemTotal = num(gTotal) }
        if (g.freq) gpuMhz = num(gFreq)
        gpuBusy = g.busy ? num(gBusy) / 100 : g.freq && g.max ? Math.min(1, gpuMhz / Math.max(1, num(gMax))) : -1      // Intel: clock speed, not load
        if (gpuBusy >= 0) gpuHist = [...gpuHist.slice(-59), gpuBusy]
    }
    property string uptime: ""
    property real load: 0
    property var _cpu: null
    property var _net: null

    function kb(n) { return bytes(n * 1024) }
    function bytes(b) { const u = ["B", "KB", "MB", "GB", "TB"]; let i = 0; while (b >= 1000 && i < 4) { b /= 1024; i++ } const s = (b >= 100 || i === 0 ? Math.round(b) : b.toFixed(1)) + " " + u[i]; return Lang.rtl ? "\u2066" + s + "\u2069" : s }   // isolated, so that "1.9 GB" keeps its order inside Arabic text

    FileView { id: fStat; path: "/proc/stat"; blockLoading: true; preload: false }
    FileView { id: fMem; path: "/proc/meminfo"; blockLoading: true; preload: false }
    FileView { id: fNet; path: "/proc/net/dev"; blockLoading: true; preload: false }
    FileView { id: fUp; path: "/proc/uptime"; blockLoading: true; preload: false }
    FileView { id: fLoad; path: "/proc/loadavg"; blockLoading: true; preload: false }
    function poll() {
        fStat.reload(); fMem.reload(); fNet.reload(); fUp.reload(); fLoad.reload()
        const c = fStat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        const idle = c[3] + c[4], tot = c.slice(0, 8).reduce((a, b) => a + b, 0)
        if (_cpu && tot > _cpu.tot) cpu = Math.max(0, 1 - (idle - _cpu.idle) / (tot - _cpu.tot))
        _cpu = { idle: idle, tot: tot }
        const m = {}; for (const l of fMem.text().split("\n")) { const p = l.split(/[:\s]+/); m[p[0]] = Number(p[1]) }
        memTotal = m.MemTotal; memAvail = m.MemAvailable; swapTotal = m.SwapTotal; swapUsed = m.SwapTotal - m.SwapFree
        let rx = 0, tx = 0; for (const l of fNet.text().split("\n").slice(2)) { const p = l.trim().split(/[:\s]+/); if (p[0] && p[0] !== "lo") { rx += Number(p[1]); tx += Number(p[9]) } }
        const now = Date.now(); if (_net) { const dt = (now - _net.t) / 1000; down = Math.max(0, (rx - _net.rx) / dt); up = Math.max(0, (tx - _net.tx) / dt) } _net = { rx: rx, tx: tx, t: now }
        if (gpuUsers > 0) pollGpu()
        downHist = [...downHist.slice(-59), down]; upHist = [...upHist.slice(-59), up]
        cpuHist = [...cpuHist.slice(-59), cpu]; memHist = [...memHist.slice(-59), mem]
        const s = Number(fUp.text().split(" ")[0]), d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), mi = Math.floor(s % 3600 / 60)
        uptime = (d ? d + " d " : "") + (h ? h + " h " : "") + mi + qsTr(" min")
        load = Number(fLoad.text().split(" ")[0])
    }
    Timer { interval: root.interval; repeat: true; running: root.users > 0 && !Perf.frozen; triggeredOnStart: true; onTriggered: root.poll() }
    Timer { interval: 60000; repeat: true; running: root.users > 0 && !Perf.frozen; triggeredOnStart: true; onTriggered: df.running = true }
    Process {
        id: df
        command: ["df", "-PB1", "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "squashfs", "-x", "erofs"]
        stdout: StdioCollector { onStreamFinished: {
            const seen = {}; const out = []
            for (const l of text.trim().split("\n").slice(1)) { const p = l.split(/\s+/); if (p.length < 6 || seen[p[5]] || /^\/(boot|run\/archiso)/.test(p[5])) continue; seen[p[5]] = 1; out.push({ dev: p[0], size: +p[1], used: +p[2], avail: +p[3], mount: p.slice(5).join(" ") }) }
            root.disks = out
        } }
    }
}
