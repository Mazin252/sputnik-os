import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.ui

// Floating dock. The window is taller than the visible dock so magnified icons and labels are not cut off; the empty part
// passes clicks through (input mask) and is fully transparent, so it is not blurred either.
PanelWindow {
    id: win
    readonly property bool vertical: Config.d.dockEdge !== "bottom"
    readonly property bool leftEdge: Config.d.dockEdge === "left"
    readonly property int icon: Config.d.dockIcon
    readonly property int thick: icon + 24
    readonly property int gap: 12
    readonly property int head: 54
    readonly property bool filled: Hypr.filled(screen.name)          // a maximised window: same as "hide automatically"
    property bool called: false
    readonly property bool hiddenNow: (Config.d.dockAutohide || filled) && !(filled ? called : hover.hovered) && !Panels.context && !peek.running && !preview.shown
    anchors { bottom: !vertical; left: vertical && leftEdge; right: vertical && !leftEdge }
    implicitWidth: vertical ? thick + gap + head : Math.min(screen.width, row.width + 120)
    implicitHeight: vertical ? Math.min(screen.height - 60, row.height + 120) : thick + gap + head
    exclusiveZone: Config.d.dockAutohide || filled ? 0 : thick + gap
    color: "transparent"
    // above the launchpad, like the rest of the time above the windows
    WlrLayershell.layer: Panels.open === "launchpad" ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "sputnik-dock"
    Component.onCompleted: Grab.add(win)
    Component.onDestruction: Grab.remove(win)
    mask: Region { item: win.hiddenNow ? edge : Config.d.dockAutohide || win.filled ? reach : body }
    Timer { id: peek; interval: 900; running: true }

    Item { id: edge; width: win.vertical ? 4 : parent.width; height: win.vertical ? parent.height : 4
        x: win.vertical && !win.leftEdge ? parent.width - 4 : 0; y: win.vertical ? 0 : parent.height - 4 }
    // a dock that came back must not leave again because the pointer rests in the gap between it and the edge of the screen
    Item { id: reach; width: win.vertical ? win.thick + win.gap : body.width; height: win.vertical ? body.height : win.thick + win.gap
        x: win.vertical ? (win.leftEdge ? 0 : win.width - width) : body.x; y: win.vertical ? body.y : win.height - height }
    HoverHandler { id: hover; onHoveredChanged: { rest.stop(); gone.stop(); if (hovered) rest.start(); else gone.start() } }
    Timer { id: rest; interval: 160; onTriggered: win.called = true }
    Timer { id: gone; interval: 350; onTriggered: win.called = false }

    // windows grouped per application
    property var pinned: Config.d.dockApps
    property var items: {
        const groups = {}, order = []
        for (const id of pinned) { groups[id] = { id: id, entry: Apps.byId(id), wins: [], pinned: true }; order.push(id) }
        for (const t of Hypr.windows) {
            const c = Hypr.cls(t); if (!c) continue
            const e = Apps.forClass(c), id = e ? e.id : c
            if (!groups[id]) { groups[id] = { id: id, entry: e, wins: [], pinned: false, cls: c }; order.push(id) }
            groups[id].wins.push(t)
        }
        return order.map(k => groups[k]).filter(g => g.entry || g.wins.length)
    }

    Glass {
        id: body
        strength: 1.1
        own: Config.d.opDock
        bare: !Config.d.dockGlass
        radius: 24
        strongLine: true
        width: win.vertical ? win.thick : row.width + 24
        height: win.vertical ? row.height + 24 : win.thick
        x: win.vertical ? (win.leftEdge ? win.gap : win.width - width - win.gap) + (win.hiddenNow ? (win.leftEdge ? -1 : 1) * (width + win.gap) : 0) : (win.width - width) / 2
        y: win.vertical ? (win.height - height) / 2 : win.height - height - win.gap + (win.hiddenNow ? height + win.gap : 0)
        opacity: win.hiddenNow ? 0 : 1
        Behavior on x { enabled: win.vertical; NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: !win.vertical; NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Motion.widget } }
    }
    Grid {
        id: row
        LayoutMirroring.enabled: Lang.rtl
        move: Transition { enabled: Motion.on; NumberAnimation { properties: "x,y"; duration: Motion.widget; easing.type: Easing.OutCubic } }
        x: body.x + (win.vertical ? (win.thick - width) / 2 : 12)
        y: body.y + (win.vertical ? 12 : (win.thick - height) / 2)
        opacity: body.opacity
        rows: win.vertical ? -1 : 1
        columns: win.vertical ? 1 : -1
        spacing: Config.d.dockGap
        DockItem {
            dock: win; special: true; label: qsTr("Launchpad"); iconName: "sputnik-launchpad"
            onTapped: Panels.toggle("launchpad", win.screen)
            lit: Panels.open === "launchpad"
        }
        Repeater {
            id: rep
            model: ScriptModel { values: win.items; objectProp: "id" }
            DockItem { required property var modelData; dock: win; app: modelData }
        }
    }
    // which icon the pointer is nearest to, for neighbour magnification
    property real pointer: hover.hovered && !win.hiddenNow ? (win.vertical ? hover.point.position.y - row.y : hover.point.position.x - row.x) : -9999

    DockPreview { id: preview; dock: win }
    function showPreview(item) { preview.target = item; preview.arm() }
    function hidePreview() { preview.leave() }
}
