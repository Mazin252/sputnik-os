import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.common
import qs.ui

// Wallpaper with a circular reveal when it changes (reference 08) and the Sputnik mark.
PanelWindow {
    id: win
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "#000000"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "sputnik-wallpaper"
    property string current: ""
    property string next: ""
    readonly property string wanted: Config.d.wallpaper
    Component.onCompleted: current = wanted
    onWantedChanged: if (wanted !== current) { if (current) next = wanted; else current = wanted }
    component Paper: Image { fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; sourceSize: Qt.size(win.width * win.devicePixelRatio, 0) }
    Paper { id: base; anchors.fill: parent; source: win.current ? "file://" + win.current : "" }
    ClippingRectangle {
        id: hole
        property real d: 0
        readonly property real full: Math.ceil(Math.sqrt(win.width * win.width + win.height * win.height))
        width: d; height: d; radius: d / 2
        anchors.centerIn: parent
        color: "transparent"
        visible: d > 0
        Paper {
            id: incoming
            width: win.width; height: win.height
            x: (hole.d - win.width) / 2; y: (hole.d - win.height) / 2
            source: win.next ? "file://" + win.next : ""
            onStatusChanged: {
                if (status === Image.Ready) { if (win.next === win.current) return;      // loaded once more because the screen changed its size
                    if (Motion.on && !Perf.plain) grow.start(); else win.commit() }
                else if (status === Image.Error) win.next = ""
            }
        }
        NumberAnimation { id: grow; target: hole; property: "d"; from: 0; to: hole.full; duration: 620 * Math.max(0.5, Motion.k); easing.type: Easing.InOutCubic; onFinished: win.commit() }
    }
    // first picture after login: out of the black of the boot screen
    Rectangle { id: dark; anchors.fill: parent; color: "#000000"; z: 9; visible: opacity > 0
        NumberAnimation { id: dawn; target: dark; property: "opacity"; to: 0; duration: Motion.on ? 620 : 0; easing.type: Easing.OutCubic } }
    Connections { target: base; function onStatusChanged() { if (base.status !== Image.Loading && dark.opacity === 1) dawn.start() } }
    // frame timing for "sputnik-ipc frames start / report" (used by the performance tests; idle otherwise)
    FrameAnimation { running: FrameLog.on; onTriggered: FrameLog.add(frameTime) }
    function commit() { if (next) current = next; settle.restart() }
    Timer { id: settle; interval: 350; onTriggered: { hole.d = 0; win.next = ""; if (win.wanted !== win.current) win.next = win.wanted } }

    Column {
        visible: Config.d.branding
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.335
        spacing: 2
        opacity: 0.95
        Star { dim: Math.round(win.height * 0.085); anchors.horizontalCenter: parent.horizontalCenter }
        Item { width: 1; height: win.height * 0.012 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "SPUTNIK OS"; color: Theme.dark ? "#f4f7ff" : "#1b2c49"; font.family: Theme.font; font.weight: 450; font.pixelSize: win.height * 0.034; font.letterSpacing: win.height * 0.0022; style: Text.Raised; styleColor: Theme.dark ? "#30000814" : "#40ffffff" }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "ARCH REBORN"; color: Theme.dark ? "#c9d6ee" : "#3d5479"; font.family: Theme.font; font.weight: 450; font.pixelSize: win.height * 0.0148; font.letterSpacing: win.height * 0.0028; style: Text.Raised; styleColor: Theme.dark ? "#30000814" : "#40ffffff" }
    }
}
