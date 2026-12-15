pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property bool recording: rec.running
    property bool canBrightness: false
    property real brightness: 0
    function run(cmd) { Quickshell.execDetached(cmd) }
    function app(name, arg) { Quickshell.execDetached({ command: arg ? ["sputnik-app", name, arg] : ["sputnik-app", name], environment: Lang.env }) }
    function shutdown() { run(["systemctl", "poweroff"]) }
    function reboot() { run(["systemctl", "reboot"]) }
    function suspend() { run(["systemctl", "suspend"]) }
    function logout() { Hypr.exit() }
    function screenshot(kind) { run(["/usr/lib/sputnik/screenshot", kind]) }
    function record() { if (rec.running) rec.signal(2); else rec.running = true }
    Process { id: rec; command: ["/usr/lib/sputnik/record"] }
    function setBrightness(v) { brightness = v; run(["brightnessctl", "-q", "-c", "backlight", "set", Math.max(1, Math.round(v * 100)) + "%"]) }
    Process {
        running: true
        command: ["sh", "-c", "brightnessctl -m -c backlight 2>/dev/null | head -1"]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim().split(","); root.canBrightness = p.length >= 5; if (root.canBrightness) root.brightness = parseInt(p[3]) / 100 } }
    }
    property bool night: false
    Process { command: ["hyprsunset", "-t", String(Config.d.nightTemp)]; running: root.night && Config.d.nightLight }
    property bool airplane: false
    function setAirplane(on) { airplane = on; run(["nmcli", "radio", "all", on ? "off" : "on"]); Net.setBt(!on) }
}
