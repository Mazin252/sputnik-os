import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.ui

// Workspace overview: live previews, drag windows between workspaces.
PanelWindow {
    id: win
    property string mon: ""
    readonly property bool shown: Panels.open === "overview" && Panels.target === mon
    visible: shown
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "sputnik-overlay"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onShownChanged: if (shown) { at = Hypr.workspace; Hyprland.refreshToplevels(); enter.restart() }
    property real k: 1
    property int at: 1                          // chosen with the arrow keys
    NumberAnimation { id: enter; target: win; property: "k"; from: 0; to: 1; duration: Motion.popupIn * 1.2; easing.type: Easing.OutCubic }
    Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.background, 0.55) }
    MouseArea { anchors.fill: parent; onClicked: Panels.close() }
    Item { focus: win.shown; Keys.onEscapePressed: Panels.close(); Keys.onPressed: e => { const step = { [Qt.Key_Right]: Lang.rtl ? -1 : 1, [Qt.Key_Left]: Lang.rtl ? 1 : -1, [Qt.Key_Down]: win.cols, [Qt.Key_Up]: -win.cols }[e.key]; if (step) { win.at = Math.max(1, Math.min(win.n, win.at + step)); return } if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { Panels.close(); if (win.at > Hypr.wsCount) Hypr.addWorkspace(); else Hypr.go(win.at); return } if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) { Panels.close(); Hypr.go(e.key - Qt.Key_0) } } }
    readonly property int n: Math.min(9, Hypr.wsCount + 1)
    readonly property int cols: n <= 6 ? 3 : 4
    readonly property real cw: Math.min(540, (width - 160 - (cols - 1) * 24) / cols)
    readonly property real ch: cw * height / width
    readonly property real sx: cw / width
    Text { anchors.horizontalCenter: parent.horizontalCenter; y: grid.y - 66; text: qsTr("Workspaces"); color: Theme.text; font.family: Theme.font; font.pixelSize: 26; font.weight: 620 }
    Grid {
        id: grid
        LayoutMirroring.enabled: Lang.rtl
        anchors.centerIn: parent
        columns: win.cols; spacing: 24
        scale: 0.96 + 0.04 * win.k
        Repeater {
            model: win.shown ? win.n : 0
            Column {
                id: wsp
                required property int index
                readonly property int ws: index + 1
                readonly property bool fresh: ws > Hypr.wsCount
                spacing: 8
                Rectangle {
                    id: pane
                    width: win.cw; height: win.ch; radius: 18; clip: true
                    color: Theme.alpha(Theme.surface, fresh ? 0.25 : 0.55)
                    border.width: drop.containsDrag || win.at === ws ? 3 : Hypr.workspace === ws ? 2 : 1
                    border.color: drop.containsDrag || win.at === ws || Hypr.workspace === ws ? Theme.accent : Theme.line
                    Round { visible: !fresh; anchors { fill: parent; margins: 2 } radius: 16; source: "file://" + Config.d.wallpaper; px: 540; opacity: 0.75 }
                    Icon { visible: fresh; anchors.centerIn: parent; name: "add"; size: 44; color: Theme.text2 }
                    Tap { id: pt; anchors.fill: parent; onClicked: { Panels.close(); if (wsp.fresh) Hypr.addWorkspace(); else Hypr.go(ws) } }
                    DropArea { id: drop; anchors.fill: parent; keys: ["sputnik-window"]; onDropped: d => { if (wsp.fresh) Config.d.workspaces = ws; Hypr.moveTo(d.source.top_, ws) } }
                    Btn { visible: !wsp.fresh && Hypr.wsCount > 1; z: 40; anchors { right: parent.right; top: parent.top; margins: 8 } size: 28; round: true; icon: "close"; kind: "danger"; color: hot ? Theme.error : Theme.alpha(Theme.background, 0.75); tint: "#ffffff"; opacity: pt.hot || hot ? 1 : 0; onClicked: Hypr.removeWorkspace(wsp.ws)
                        Behavior on opacity { NumberAnimation { duration: Motion.hover } } }
                    Repeater {
                        model: Hypr.windows.filter(t => t.workspace?.id === ws && t.lastIpcObject?.at)
                        Item {
                            id: w
                            required property var modelData
                            property var top_: modelData
                            readonly property var o: modelData.lastIpcObject
                            x: (o.at[0] - win.screen.x) * win.sx; y: (o.at[1] - win.screen.y) * win.sx; width: o.size[0] * win.sx; height: o.size[1] * win.sx
                            Drag.active: md.drag.active; Drag.keys: ["sputnik-window"]; Drag.hotSpot: Qt.point(width / 2, height / 2)
                            z: md.drag.active ? 50 : 1
                            Rectangle { anchors.fill: parent; radius: 7; color: Theme.elevated; border.width: md.containsMouse ? 2 : 0; border.color: Theme.accent }
                            ScreencopyView { id: cap; anchors.fill: parent; captureSource: w.modelData.wayland; live: false }
                            AppIcon { anchors.centerIn: parent; size: Math.min(40, parent.height * 0.5); name: Apps.forClass(Hypr.cls(w.modelData))?.icon ?? ""; visible: !cap.hasContent }
                            // the title, while the pointer is on the window
                            Rectangle { visible: md.containsMouse && !md.drag.active; z: 3; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 } width: Math.min(wt.implicitWidth + 18, Math.max(parent.width - 8, 110)); height: 22; radius: 11; color: Theme.alpha(Theme.background, 0.88); T { id: wt; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 14); text: w.modelData.title; size: 11 } }
                            MouseArea { id: md; anchors.fill: parent; hoverEnabled: true; drag.target: w; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                onClicked: m => { if (m.button === Qt.MiddleButton) Hypr.close(w.modelData); else { Panels.close(); Hypr.focus(w.modelData) } }
                                onReleased: { if (drag.active) { w.Drag.drop(); w.x = Qt.binding(() => (w.o.at[0] - win.screen.x) * win.sx); w.y = Qt.binding(() => (w.o.at[1] - win.screen.y) * win.sx) } } }
                        }
                    }
                }
                Field {
                    visible: !fresh; width: win.cw; height: 32; radius: 10; size: 13; color: "transparent"; border.color: input.activeFocus ? Theme.accent : "transparent"
                    text: Config.d.workspaceNames[String(ws)] ?? ""; hint: qsTr("Workspace ") + ws
                    input.horizontalAlignment: TextInput.AlignHCenter
                    onAccepted: t => { const m = Object.assign({}, Config.d.workspaceNames); if (t.trim()) m[String(ws)] = t.trim(); else delete m[String(ws)]; Config.d.workspaceNames = m; input.focus = false }
                }
            }
        }
    }
}
