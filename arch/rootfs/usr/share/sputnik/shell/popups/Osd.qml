import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.ui

// Volume and brightness indicator.
PanelWindow {
    id: win
    property bool ready: false
    property string kind: "volume"
    anchors.bottom: true
    margins.bottom: 120
    exclusiveZone: 0
    visible: hide.running && Panels.open !== "quicksettings"
    color: "transparent"
    implicitWidth: 268; implicitHeight: 56
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "sputnik-popup"
    mask: Region {}
    Timer { interval: 3500; running: true; onTriggered: win.ready = true }
    Timer { id: hide; interval: 1500 }
    Connections { target: Audio; function onVolumeChanged() { win.pop("volume") } function onMutedChanged() { win.pop("volume") } }
    Connections { target: Actions; function onBrightnessChanged() { win.pop("brightness") } }
    function pop(k) { if (!ready) return; kind = k; hide.restart() }
    Glass { anchors.fill: parent; radius: 28; strength: 1.5; own: Config.d.opPopup; strongLine: true }
    Row {
        anchors.centerIn: parent; spacing: 14
        Icon { name: win.kind === "volume" ? Audio.icon : "light_mode"; size: 24; anchors.verticalCenter: parent.verticalCenter }
        Meter { width: 150; height: 7; anchors.verticalCenter: parent.verticalCenter; value: win.kind === "volume" ? (Audio.muted ? 0 : Audio.volume) : Actions.brightness }
        T { width: 34; text: Math.round((win.kind === "volume" ? (Audio.muted ? 0 : Audio.volume) : Actions.brightness) * 100); size: 14; weight: 600; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight }
    }
}
