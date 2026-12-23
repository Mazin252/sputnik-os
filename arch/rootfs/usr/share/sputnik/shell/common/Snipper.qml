pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// State of the snipping tool (popups/Snip.qml shows it on every screen).
Singleton {
    id: root
    property bool open: false
    property string mode: "rect"               // rect | window | screen | free: the last one is remembered while signed in
    property bool record: false
    property int delay: 0
    property int stamp: 0
    readonly property string helper: "/usr/lib/sputnik/screenshot"
    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") + "/sputnik-snip"
    readonly property var modes: [["rect", "crop_free", qsTr("Rectangle")], ["window", "web_asset", qsTr("Window")], ["screen", "monitor", qsTr("Whole screen")]].concat(record ? [] : [["free", "gesture", qsTr("Free-form")]])
    function picture(mon) { return "file://" + dir + "/" + mon + ".png?" + stamp }
    function start(rec) {
        if (open) { close(); return }
        if (freeze.running) return
        Panels.close(); record = rec === true; if (record && mode === "free") mode = "rect"
        settle.interval = 40; settle.restart()
    }
    function wait() { open = false; settle.interval = delay * 1000; settle.restart() }
    Timer { id: settle; onTriggered: { freeze.command = [root.helper, "freeze", root.dir, ...Quickshell.screens.map(s => s.name)]; freeze.running = true } }
    Process { id: freeze; onExited: c => { if (c !== 0) { Actions.screenshot("full"); return } root.stamp++; root.delay = 0; root.open = true } }
    function setRecord(on) { record = on; if (on && mode === "free") mode = "rect" }
    function close() { open = false; tidy.restart() }
    // the still pictures show everything that was on the screen: they do not stay in memory
    Timer { id: tidy; interval: 200; onTriggered: if (!root.open && !work.running) Quickshell.execDetached(["find", root.dir, "-maxdepth", "1", "-name", "*.png", "-delete"]) }
    Process { id: work; onExited: tidy.restart() }
    function crop(mon, x, y, w, h) { open = false; one([helper, "crop", dir + "/" + mon + ".png", w + "x" + h + "+" + x + "+" + y]) }
    function finish(file) { open = false; one([helper, "done", file]) }
    // the helper waits for the buttons of its notification: it must not hold up the next picture
    function one(cmd) { Quickshell.execDetached(cmd); late.restart() }
    Timer { id: late; interval: 4000; onTriggered: tidy.restart() }     // not close(): the next one may be open already
    function startRecording(mon, r) { close(); Actions.record(r ? ["-g", r.x + "," + r.y + " " + r.w + "x" + r.h] : ["-o", mon]) }
}
