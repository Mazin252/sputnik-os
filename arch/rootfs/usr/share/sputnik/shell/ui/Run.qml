import QtQuick
import Quickshell.Io
// Runs a command and hands over its output: Run { cmd: [...]; onDone: (out, code) => ... }
Process {
    id: root
    property bool auto: false
    property string out: ""
    property string err: ""
    signal done(string out, int code)
    stdout: StdioCollector { id: o }
    stderr: StdioCollector { id: e }
    running: auto
    onExited: code => { root.out = o.text; root.err = e.text; root.done(o.text, code) }
    function go(c) { if (running) return; if (c) command = c; running = true }
}
