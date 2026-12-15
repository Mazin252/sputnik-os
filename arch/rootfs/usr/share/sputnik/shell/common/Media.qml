pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: root
    readonly property var players: Mpris.players.values
    property var chosen: null
    readonly property var player: (chosen && players.includes(chosen)) ? chosen : (players.find(p => p.isPlaying) ?? players[0] ?? null)
    readonly property bool active: player !== null
    readonly property string title: player?.trackTitle || player?.identity || ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property bool playing: player?.isPlaying ?? false
    property int watchers: 0
    function toggle() { if (player?.canTogglePlaying) player.togglePlaying() }
    function next() { if (player?.canGoNext) player.next() }
    function previous() { if (player?.canGoPrevious) player.previous() }
    function time(s) { if (!(s >= 0)) return "0:00"; s = Math.floor(s); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    Timer { interval: 1000; repeat: true; running: root.watchers > 0 && root.playing && !Perf.frozen; onTriggered: root.player.positionChanged() }
}
