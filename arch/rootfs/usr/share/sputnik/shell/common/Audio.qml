pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool hasSink: !!sink && !!sink.audio
    readonly property bool hasSource: !!source && !!source.audio
    readonly property real volume: hasSink ? sink.audio.volume : 0
    readonly property bool muted: hasSink ? sink.audio.muted : true
    readonly property real micVolume: hasSource ? source.audio.volume : 0
    readonly property bool micMuted: hasSource ? source.audio.muted : true
    readonly property string icon: !hasSink || muted || volume <= 0 ? "volume_off" : volume < 0.45 ? "volume_down" : "volume_up"
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    // real microphones: not the cleaner itself, not the sound of the speakers
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && !/^(sputnik_|input\.)|\.monitor$/.test(n.name))
    readonly property bool cleaning: Config.d.micClean
    function setSource(n) { Pipewire.preferredDefaultAudioSource = n }
    function setVolume(v) { if (hasSink) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)) } }
    function toggleMute() { if (hasSink) sink.audio.muted = !sink.audio.muted }
    function setMic(v) { if (hasSource) source.audio.volume = Math.max(0, Math.min(1, v)) }
    function toggleMic() { if (hasSource) source.audio.muted = !source.audio.muted }
    function setSink(n) { Pipewire.preferredDefaultAudioSink = n }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource, ...root.sinks, ...root.sources] }
}
