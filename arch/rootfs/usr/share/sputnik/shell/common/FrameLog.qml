pragma Singleton
import Quickshell
import QtQuick
Singleton {
    id: root
    property bool on: false
    property var t: []
    function add(s) { t.push(s * 1000) }
    function start() { t = []; on = true }
    function report() { on = false; const a = t.slice(2).sort((x, y) => x - y), n = a.length; if (!n) return "no frames"; const sum = a.reduce((x, y) => x + y, 0); return `frames ${n}  average ${(1000 * n / sum).toFixed(1)} fps  median ${a[n >> 1].toFixed(1)} ms  95th ${a[Math.floor(n * 0.95)].toFixed(1)} ms  longest ${a[n - 1].toFixed(1)} ms  over 25 ms: ${a.filter(x => x > 25).length}` }
}
