pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The person at the computer: name and profile picture (~/.face, made by lib/sputnik/face)
Singleton {
    id: root
    readonly property string user: Quickshell.env("USER") || "user"
    property string full: user
    property string face: ""               // changes with every new picture ("?n" would not work for files), so pictures reload
    property var builtin: []
    property string error: ""
    readonly property string home: Quickshell.env("HOME") || "/"
    function look() { probe.running = true }
    function set(file, x, y, size) { error = ""; job.command = size > 0 ? ["/usr/lib/sputnik/face", "set", file, String(Math.round(x)), String(Math.round(y)), String(Math.floor(size))] : ["/usr/lib/sputnik/face", "set", file]; job.running = true }
    function clear() { error = ""; job.command = ["/usr/lib/sputnik/face", "clear"]; job.running = true }
    function loadBuiltin() { if (!builtin.length) list.running = true }
    // a link with the time of the picture in its name: Qt keeps pictures by path
    Process { id: probe; running: true
        command: ["sh", "-c", 'n=$(getent passwd "$1" | cut -d: -f5 | cut -d, -f1); echo "$n"; f=$HOME/.face; [ -f "$f" ] || exit 0; d=$XDG_RUNTIME_DIR/sputnik-face; mkdir -p "$d"; l=$d/$(stat -c %Y%s "$f").png; [ -L "$l" ] || ln -s "$f" "$l"; echo "$l"', "x", root.user]
        stdout: StdioCollector { onStreamFinished: { const l = text.split("\n"); root.full = l[0] || root.user; root.face = l[1] ?? "" } } }
    Process { id: job; stderr: StdioCollector { id: err } onExited: c => { if (c !== 0) root.error = err.text.trim() || "error"; root.look(); if (c === 0) Quickshell.execDetached(["sputnik-ipc", "desktop", "face"]) } }
    Process { id: list; command: ["sh", "-c", "ls /usr/share/sputnik/faces/*.png"]; stdout: StdioCollector { onStreamFinished: root.builtin = text.trim().split("\n").filter(x => x) } }
}
