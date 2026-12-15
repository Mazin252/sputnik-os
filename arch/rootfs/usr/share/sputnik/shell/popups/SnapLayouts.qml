import QtQuick
import Quickshell
import qs.common
import qs.ui

// Snap layouts (Super + Z, or right click on a maximise button): click a part, the window goes there. Keys 1 to 6, then 1 to 4.
Popup {
    id: pop
    name: "snaplayouts"
    pw: 470; ph: 262
    anchors { top: true }
    margins.top: 56
    content: Item {
        id: root
        property int chosen: -1
        // [zone, x, y, w, h] as fractions: the same zones as in sputnik.lua
        readonly property var layouts: [
            [["left", 0, 0, .5, 1], ["right", .5, 0, .5, 1]],
            [["wide1", 0, 0, .667, 1], ["third3", .667, 0, .333, 1]],
            [["third1", 0, 0, .333, 1], ["third2", .333, 0, .333, 1], ["third3", .667, 0, .333, 1]],
            [["left", 0, 0, .5, 1], ["topright", .5, 0, .5, .5], ["bottomright", .5, .5, .5, .5]],
            [["topleft", 0, 0, .5, .5], ["topright", .5, 0, .5, .5], ["bottomleft", 0, .5, .5, .5], ["bottomright", .5, .5, .5, .5]],
            [["quarter1", 0, 0, .25, 1], ["middle", .25, 0, .5, 1], ["quarter4", .75, 0, .25, 1]] ]
        function go(z) { later.zone = z; later.restart() }
        Timer { id: later; property string zone; interval: 40; onTriggered: { Panels.close(); Hypr.lua(`Sputnik.snap("${zone}", Sputnik.front())`) } }
        Item { focus: true; Keys.onEscapePressed: Panels.close()
            Keys.onPressed: e => { const n = e.key - Qt.Key_1; if (n < 0 || n > 5) return; e.accepted = true
                if (root.chosen < 0) root.chosen = n; else if (root.layouts[root.chosen][n]) root.go(root.layouts[root.chosen][n][0]) } }
        T { anchors.left: parent.left; anchors.leftMargin: 20; y: 14; text: qsTr("Snap layouts"); size: 15; weight: 640 }
        Grid {
            anchors.horizontalCenter: parent.horizontalCenter; y: 48; columns: 3; spacing: 14
            Repeater { model: root.layouts
                Rectangle {
                    id: lay
                    required property var modelData
                    required property int index
                    width: 134; height: 88; radius: 12; color: "transparent"; border.width: root.chosen === index ? 2 : 0; border.color: Theme.accent
                    Repeater { model: lay.modelData
                        Rectangle {
                            id: part
                            required property var modelData
                            required property int index
                            x: 5.5 + modelData[1] * 126; y: 5.5 + modelData[2] * 80; width: modelData[3] * 126 - 3; height: modelData[4] * 80 - 3; radius: 6
                            color: zt.hot ? Theme.accent : Theme.press; border.width: 1; border.color: Theme.line
                            Behavior on color { ColorAnimation { duration: Motion.hover } }
                            T { anchors.centerIn: parent; text: root.chosen === lay.index ? String(part.index + 1) : root.chosen < 0 && part.index === 0 ? String(lay.index + 1) : ""; size: 12; color: zt.hot ? Theme.accentInk : Theme.text2 }
                            Tap { id: zt; anchors.fill: parent; onClicked: root.go(part.modelData[0]) }
                        } }
                } }
        }
    }
}
