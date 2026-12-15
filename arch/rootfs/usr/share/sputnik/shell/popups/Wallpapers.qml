import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.ui

Popup {
    id: pop
    name: "wallpapers"
    pw: Math.min(1240, (screen?.width ?? 1920) - 120)
    ph: 262
    anchors.bottom: true
    margins.bottom: 14
    content: Item {
        id: root
        property var list: []
        Process { running: true; command: ["/usr/lib/sputnik/list-wallpapers"]; stdout: StdioCollector { onStreamFinished: root.list = text.trim().split("\n").filter(x => x) } }
        Row { anchors.left: parent.left; anchors.leftMargin: 22; y: 16; spacing: 14; T { text: qsTr("Wallpapers"); size: 17; weight: 640; height: 32 } T { text: qsTr("Colours of the desktop follow the picture"); size: 13; dim: true; height: 32 } }
        Row { anchors { right: parent.right; rightMargin: 16 } y: 14; spacing: 8
            Btn { text: qsTr("Adapt colors"); icon: "palette"; kind: "fill"; checked: Config.d.adaptive; onClicked: Config.d.adaptive = !Config.d.adaptive }
            Btn { text: qsTr("Add picture"); icon: "add"; kind: "fill"; onClicked: { pick.running = true } } }
        Process { id: pick; command: ["/usr/lib/sputnik/pick-file", "image"]; stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) Config.d.wallpaper = p } } }
        ListView {
            id: lv
            anchors { fill: parent; topMargin: 62; leftMargin: 20; rightMargin: 20; bottomMargin: 18 }
            orientation: ListView.Horizontal; spacing: 14; clip: true
            model: root.list; cacheBuffer: 800
            focus: true; keyNavigationWraps: true
            Keys.onReturnPressed: if (currentItem) Config.d.wallpaper = root.list[currentIndex]
            WheelHandler { onWheel: e => lv.contentX = Math.max(0, Math.min(lv.contentWidth - lv.width, lv.contentX - e.angleDelta.y)) }
            delegate: Item {
                required property string modelData
                readonly property bool on: Config.d.wallpaper === modelData
                width: 292; height: lv.height
                Round { anchors.fill: parent; radius: 18; source: "file://" + modelData; px: 420; scale: wt.pressed ? 0.97 : 1; Behavior on scale { NumberAnimation { duration: Motion.press } }
                    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 44; gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "#b0000814" } } }
                    T { anchors { left: parent.left; bottom: parent.bottom; margins: 12 } text: modelData.split("/").pop().replace(/\.\w+$/, "").replace(/[-_]/g, " ").replace(/\b\w/g, c => c.toUpperCase()); size: 13; weight: 600; color: "#fff" } }
                Rectangle { anchors.fill: parent; radius: 18; color: "transparent"; border.width: on ? 3 : wt.hot ? 2 : 1; border.color: on ? Theme.accent : wt.hot ? Theme.lineStrong : Theme.line }
                Tap { id: wt; anchors.fill: parent; onClicked: Config.d.wallpaper = modelData }
            }
        }
    }
}
