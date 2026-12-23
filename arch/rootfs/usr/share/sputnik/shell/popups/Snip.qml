import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.common
import qs.ui

// The snipping tool (Super + Shift + S or Print), as people know it from Windows: the screen stands still and gets darker, a bar at
// the top offers rectangle, window, whole screen and free-form, and the result is copied and saved. The same bar starts a recording.
PanelWindow {
    id: win
    property string mon: ""
    readonly property bool shown: Snipper.open
    readonly property bool main: Panels.target === mon
    visible: shown
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "sputnik-snip"
    WlrLayershell.keyboardFocus: shown && main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Loader {
        anchors.fill: parent
        active: win.shown
        focus: true
        onLoaded: item.forceActiveFocus()
        sourceComponent: Item {
            id: root
            focus: true
            readonly property real px: still.implicitWidth > 0 ? still.implicitWidth / width : 1      // real pixels for each point
            property var sel: null                 // { x, y, w, h }
            property var path: []
            property point from
            property point at: Qt.point(-1, -1)
            property bool down: false
            readonly property var origin: ({ x: win.screen.x, y: win.screen.y })
            // windows of the workspace on this screen, the front one first
            readonly property var wins: Hypr.windows.filter(t => t.lastIpcObject?.at && !Hypr.isHidden(t) && t.monitor?.name === win.mon && t.workspace?.id === t.monitor?.activeWorkspace?.id)
                .sort((a, b) => a.lastIpcObject.focusHistoryID - b.lastIpcObject.focusHistoryID)
                .map(t => { const o = t.lastIpcObject, x = Math.max(0, o.at[0] - origin.x), y = Math.max(0, o.at[1] - origin.y); return { x: x, y: y, w: Math.min(width, o.at[0] - origin.x + o.size[0]) - x, h: Math.min(height, o.at[1] - origin.y + o.size[1]) - y } })
            readonly property var under: Snipper.mode === "window" && at.x >= 0 ? wins.find(w => at.x >= w.x && at.x < w.x + w.w && at.y >= w.y && at.y < w.y + w.h) ?? null : null
            readonly property var mark: Snipper.mode === "window" ? under : Snipper.mode === "screen" ? (hover.hovered ? { x: 0, y: 0, w: width, h: height } : null) : sel
            function take(r) {
                if (Snipper.record) { Snipper.startRecording(win.mon, Snipper.mode === "screen" ? null : { x: Math.round(r.x + origin.x), y: Math.round(r.y + origin.y), w: Math.round(r.w), h: Math.round(r.h) }); return }
                const x = Math.round(r.x * px), y = Math.round(r.y * px)
                Snipper.crop(win.mon, x, y, Math.max(1, Math.min(still.implicitWidth, Math.round((r.x + r.w) * px)) - x), Math.max(1, Math.min(still.implicitHeight, Math.round((r.y + r.h) * px)) - y))
            }
            Keys.onEscapePressed: Snipper.close()
            Keys.onPressed: e => { const n = e.key - Qt.Key_1; if (n >= 0 && n < Snipper.modes.length) { Snipper.mode = Snipper.modes[n][0]; e.accepted = true } }
            HoverHandler { id: hover }

            Image { id: still; anchors.fill: parent; source: Snipper.record ? "" : Snipper.picture(win.mon); cache: false; asynchronous: false; smooth: false }
            // four dark parts around the chosen one: no shader needed, works without a graphics card
            readonly property var hole: mark ?? { x: 0, y: 0, w: 0, h: 0 }
            component Dark: Rectangle { color: "#000814"; opacity: 0.46 }
            Dark { width: parent.width; height: root.hole.y }
            Dark { y: root.hole.y; width: root.hole.x; height: root.hole.h }
            Dark { x: root.hole.x + root.hole.w; y: root.hole.y; width: parent.width - x; height: root.hole.h }
            Dark { y: root.hole.y + root.hole.h; width: parent.width; height: parent.height - y }
            Rectangle { visible: root.mark !== null && Snipper.mode !== "free"; x: root.hole.x; y: root.hole.y; width: root.hole.w; height: root.hole.h; color: "transparent"; border.width: 2; border.color: Theme.accent }
            Rectangle { visible: root.down && Snipper.mode === "rect" && root.sel !== null; x: Math.min(parent.width - width - 8, root.hole.x); y: root.hole.y > 34 ? root.hole.y - 30 : root.hole.y + 8; width: sz.implicitWidth + 18; height: 24; radius: 8; color: "#d0081428"
                T { id: sz; anchors.centerIn: parent; size: 12; color: "#ffffff"; text: Math.round(root.hole.w * root.px) + " × " + Math.round(root.hole.h * root.px) } }
            // the free-form line, and the picture cut out along it
            Canvas { id: line; anchors.fill: parent; visible: Snipper.mode === "free"
                onPaint: { const c = getContext("2d"); c.reset(); if (root.path.length < 2) return; c.lineWidth = 2.5; c.strokeStyle = String(Theme.accent); c.lineJoin = "round"; c.beginPath(); c.moveTo(root.path[0].x, root.path[0].y); for (const p of root.path) c.lineTo(p.x, p.y); c.stroke() } }
            Canvas { id: cut; visible: true; opacity: 0; property var box: null; property string url: ""
                onImageLoaded: requestPaint()
                onPaint: { if (!box || !isImageLoaded(url)) return; const c = getContext("2d"); c.reset(); c.beginPath(); root.path.forEach((p, i) => { const x = p.x * root.px - box.x, y = p.y * root.px - box.y; if (i) c.lineTo(x, y); else c.moveTo(x, y) }); c.closePath(); c.clip(); c.drawImage(url, -box.x, -box.y); done.restart() }
                Timer { id: done; interval: 30; onTriggered: { const f = Snipper.dir + "/free.png"; if (cut.save(f)) Snipper.finish(f); else Snipper.close() } }
                function go() { const xs = root.path.map(p => p.x * root.px), ys = root.path.map(p => p.y * root.px), x = Math.max(0, Math.floor(Math.min(...xs))), y = Math.max(0, Math.floor(Math.min(...ys))), r = Math.min(still.implicitWidth, Math.ceil(Math.max(...xs))), b = Math.min(still.implicitHeight, Math.ceil(Math.max(...ys)))
                    if (r - x < 6 || b - y < 6) { root.path = []; line.requestPaint(); return }
                    width = r - x; height = b - y; canvasSize = Qt.size(width, height); box = { x: x, y: y }; url = String(still.source); if (isImageLoaded(url)) requestPaint(); else loadImage(url) } }

            MouseArea {
                anchors.fill: parent; hoverEnabled: true; cursorShape: Snipper.mode === "window" || Snipper.mode === "screen" ? Qt.PointingHandCursor : Qt.CrossCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPressed: m => { if (m.button === Qt.RightButton) { Snipper.close(); return } root.from = Qt.point(m.x, m.y); root.down = true; if (Snipper.mode === "free") root.path = [{ x: m.x, y: m.y }]; root.sel = null }
                onPositionChanged: m => { const x = Math.max(0, Math.min(width, m.x)), y = Math.max(0, Math.min(height, m.y)); root.at = Qt.point(x, y); if (!root.down) return
                    if (Snipper.mode === "rect") root.sel = { x: Math.min(x, root.from.x), y: Math.min(y, root.from.y), w: Math.abs(x - root.from.x), h: Math.abs(y - root.from.y) }
                    else if (Snipper.mode === "free") { root.path.push({ x: x, y: y }); line.requestPaint() } }
                onReleased: m => { if (!root.down) return; root.down = false
                    if (Snipper.mode === "free") cut.go(); else if (Snipper.mode === "rect") { if (root.sel && root.sel.w > 4 && root.sel.h > 4) root.take(root.sel); else root.sel = null }
                    else if (root.mark) root.take(root.mark) }
                onExited: root.at = Qt.point(-1, -1)
            }
            Glass {
                visible: win.main && !root.down
                anchors.horizontalCenter: parent.horizontalCenter; y: 22; width: tools.implicitWidth + 24; height: 56; radius: 18; strength: 2.4; strongLine: true
                LayoutMirroring.enabled: Lang.rtl; LayoutMirroring.childrenInherit: true
                MouseArea { anchors.fill: parent }
                Row { id: tools; anchors.centerIn: parent; spacing: 6
                    Btn { size: 38; icon: "photo_camera"; checked: !Snipper.record; onClicked: Snipper.setRecord(false) }
                    Btn { size: 38; icon: "videocam"; checked: Snipper.record; onClicked: Snipper.setRecord(true) }
                    Rectangle { width: 1; height: 26; color: Theme.line; anchors.verticalCenter: parent.verticalCenter }
                    Repeater { model: Snipper.modes; Btn { required property var modelData; size: 38; icon: modelData[1]; text: modelData[2]; checked: Snipper.mode === modelData[0]; onClicked: Snipper.mode = modelData[0] } }
                    Rectangle { width: 1; height: 26; color: Theme.line; anchors.verticalCenter: parent.verticalCenter }
                    Btn { visible: !Snipper.record; size: 38; icon: "timer"; text: Snipper.delay ? qsTr("%1 s").arg(Snipper.delay) : qsTr("No delay"); onClicked: Snipper.delay = ({ 0: 3, 3: 5, 5: 10 })[Snipper.delay] ?? 0 }
                    Btn { visible: !Snipper.record && Snipper.delay > 0; size: 38; kind: "accent"; text: qsTr("Start"); onClicked: Snipper.wait() }
                    Btn { visible: Snipper.record; size: 38; icon: "volume_up"; checked: Config.d.recSound; onClicked: Config.d.recSound = !Config.d.recSound }
                    Btn { visible: Snipper.record; size: 38; icon: Config.d.recMic ? "mic" : "mic_off"; checked: Config.d.recMic; onClicked: Config.d.recMic = !Config.d.recMic }
                    Btn { size: 38; icon: "close"; onClicked: Snipper.close() }
                }
            }
        }
    }
}
