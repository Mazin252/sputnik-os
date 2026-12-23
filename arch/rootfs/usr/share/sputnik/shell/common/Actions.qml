pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    readonly property bool recording: rec.running && !saving
    property bool canBrightness: false
    property real brightness: 0
    function run(cmd) { Quickshell.execDetached(cmd) }
    function app(name, arg) { Quickshell.execDetached({ command: arg ? ["sputnik-app", name, arg] : ["sputnik-app", name], environment: Lang.env }) }
    function shutdown() { run(["systemctl", "poweroff"]) }
    function reboot() { run(["systemctl", "reboot"]) }
    function suspend() { run(["systemctl", "suspend"]) }
    function logout() { Hypr.exit() }
    function screenshot(kind) { run(["/usr/lib/sputnik/screenshot", kind]) }
    // area: ["-g", "x,y wxh"] or ["-o", screen]; none = the screen in front
    function record(area) {
        if (rec.running) { if (!saving) { saving = true; rec.signal(2) } return }
        rec.command = ["/usr/lib/sputnik/record", ...(area ?? ["-o", Hypr.monitorName]), "--sound", Config.d.recSound ? "1" : "0", "--mic", Config.d.recMic ? "1" : "0"]; saving = false; since = Date.now(); rec.running = true
    }
    property bool saving: false                // stopped: the helper only waits for the buttons of its notification
    property real since: 0
    Process { id: rec; onExited: root.saving = false }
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
