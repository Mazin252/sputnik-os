pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The list of wallpapers, and the modes that change the picture: every so many minutes, or one for the day and one for the night.
Singleton {
    id: root
    property bool active: false            // set by shell.qml: only the desktop shell changes the wallpaper
    property var list: []
    function load() { ls.running = true }
    Process { id: ls; command: ["/usr/lib/sputnik/list-wallpapers"]; stdout: StdioCollector { onStreamFinished: root.list = text.trim().split("\n").filter(x => x) } }
    readonly property var kinds: ({ "lunar-lake": "space", "deep-orbit": "space", "red-horizon": "space", "midnight": "space", "cosmic-purple": "space", "ember-nebula": "space", "aurora": "nature", "arctic-glass": "nature", "warm-dusk": "nature", "frosted-silver": "nature", "ocean-silk": "abstract", "crimson-silk": "abstract", "light-glass": "minimal", "minimal-dark": "minimal", "amoled-black": "minimal" })
    readonly property var groups: [["all", qsTr("All")], ["space", qsTr("Stars and planets")], ["nature", qsTr("Nature")], ["abstract", qsTr("Abstract")], ["minimal", qsTr("Minimal")], ["mine", qsTr("Yours")]]
    function kind(p) { return p.startsWith("/usr/share/wallpapers/sputnik/") ? kinds[p.split("/").pop().replace(".jpg", "")] ?? "space" : "mine" }
    function of(g) { return g === "all" ? list : list.filter(p => kind(p) === g) }
    function next() { if (list.length < 2) return; const i = list.indexOf(Config.d.wallpaper); Config.d.wallpaper = list[(i + 1) % list.length] }
    Timer { interval: Math.max(1, Config.d.wallMinutes) * 60000; repeat: true; running: root.active && Config.d.wallMode === "rotate" && !Perf.frozen; onTriggered: root.next() }
    readonly property string timed: Config.d.wallMode === "daynight" ? (Theme.daytime ? Config.d.wallDay || Theme.chosen.wallpaper : Config.d.wallNight) : ""
    onTimedChanged: if (active && timed) Config.d.wallpaper = timed
    onActiveChanged: { if (active && timed) Config.d.wallpaper = timed; if (active && Config.d.wallMode === "rotate") load() }
    Connections { target: Config.d; function onWallModeChanged() { if (root.active && Config.d.wallMode === "rotate" && !root.list.length) root.load() } }
}
