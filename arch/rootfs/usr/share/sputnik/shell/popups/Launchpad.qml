import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.ui

// Full-screen launchpad: the desktop blurs and dims, a glass panel holds categories and the app grid (reference 02).
PanelWindow {
    id: win
    property string mon: ""
    readonly property bool shown: Panels.open === "launchpad" && Panels.target === mon
    visible: shown
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "sputnik-overlay"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    property string group: "all"
    property string query: ""
    property int sel: 0
    property int page: 0
    readonly property int cols: 5
    readonly property int rows: 3
    readonly property int per: cols * rows
    property string folder: ""                  // the folder that is open
    readonly property var opened: folder ? Apps.arranged.find(x => x.id === folder) ?? null : null
    readonly property var apps: query ? Apps.search(query) : opened ? opened.apps : group === "all" ? Apps.arranged : Apps.inGroup(group)
    onOpenedChanged: if (folder && !opened) folder = ""
    readonly property bool canArrange: !query && !opened && group === "all"
    readonly property int pages: Math.max(1, Math.ceil(apps.length / per))
    onShownChanged: if (shown) { query = ""; input.text = ""; group = "all"; folder = ""; sel = 0; page = 0; enter.restart(); input.input.forceActiveFocus() }
    onSelChanged: page = Math.floor(sel / per)
    onAppsChanged: { if (sel >= apps.length) sel = Math.max(0, apps.length - 1) }
    function run(a) { if (a.folder) { folder = a.id; sel = 0; page = 0; return } Panels.close(); Apps.launch(a) }
    // dragging: a program onto another makes a folder, onto a folder puts it in, between two changes the order
    property var held: null
    property int over: -1
    property bool onto: false
    function aim(x, y) {                         // position inside `area`
        if (x < 0 || y < 0 || x > area.width || y > area.height) { over = -1; return }
        const c = Math.min(cols - 1, Math.floor(x / area.cw)), rw = Math.min(rows - 1, Math.floor(y / area.ch)), fx = x / area.cw - c
        const i = page * per + rw * cols + (Lang.rtl ? cols - 1 - c : c)
        onto = fx > 0.24 && fx < 0.76 && i < apps.length && !held.folder && apps[i] !== held
        over = Math.min(apps.length, !onto && (Lang.rtl ? fx <= 0.24 : fx >= 0.76) ? i + 1 : i)
    }
    function drop() {
        const h = held, t = apps[over], c = panel.mapFromItem(null, ghost.x + ghost.width / 2, ghost.y + ghost.height / 2); held = null; flip.stop()
        // let go outside the panel: onto the desktop
        if (over < 0 && !h.folder && !panel.contains(c)) { if (!Config.d.deskApps.includes(h.id)) Config.d.deskApps = [...Config.d.deskApps, h.id]; Config.d.deskShow = true; Panels.close(); return }
        if (over < 0 || t === h) return
        if (onto && t) { if (t.folder) Apps.toFolder(t.id, h); else Apps.makeFolder(t, h) } else Apps.reorder(h, t)
    }
    Timer { id: flip; property int d: 0; interval: 650; repeat: true; onTriggered: win.page = Math.max(0, Math.min(win.pages - 1, win.page + d)) }

    Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.background, 0.52) }
    MouseArea { anchors.fill: parent; onClicked: Panels.close() }

    Glass {
        id: panel
        LayoutMirroring.enabled: Lang.rtl
        LayoutMirroring.childrenInherit: true
        width: Math.min(860, win.width - 120)
        height: Math.min(800, win.height - 170)
        readonly property bool short_: height < 700
        anchors.horizontalCenter: parent.horizontalCenter
        y: 38 + (win.height - 38 - 96 - height) / 2
        radius: 30
        strength: 1.05
        strongLine: true
        property real k: 1
        NumberAnimation { id: enter; target: panel; property: "k"; from: 0; to: 1; duration: Motion.popupIn * 1.15; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.arrive }
        scale: 0.95 + 0.05 * k
        transform: Translate { y: (1 - panel.k) * 18 }
        MouseArea { anchors.fill: parent }
        // brand
        Column {
            id: brand
            anchors { top: parent.top; topMargin: panel.short_ ? 14 : 22; horizontalCenter: parent.horizontalCenter }
            spacing: 4
            Star { dim: 36; anchors.horizontalCenter: parent.horizontalCenter }
            T { visible: !panel.short_; anchors.horizontalCenter: parent.horizontalCenter; text: "SPUTNIK OS"; size: 21; weight: 560; font.letterSpacing: 4.5 }
            T { visible: !panel.short_; anchors.horizontalCenter: parent.horizontalCenter; text: qsTr("App launcher"); size: 13; dim: true; font.letterSpacing: Lang.rtl ? 0 : 1.6; font.capitalization: Font.AllUppercase }
        }

        Field {
            id: input
            anchors { top: brand.bottom; topMargin: panel.short_ ? 10 : 16; horizontalCenter: parent.horizontalCenter }
            width: parent.width - 190; height: 52; radius: 16; size: 16
            icon: "search"; hint: qsTr("Search apps")
            onEdited: t => { win.query = t; win.sel = 0; win.page = 0 }
            onAccepted: if (win.apps[win.sel]) win.run(win.apps[win.sel])
            Keys.priority: Keys.BeforeItem
            input.Keys.onPressed: e => {
                const n = win.apps.length
                if (e.key === Qt.Key_Escape) { if (win.query) { input.text = ""; win.query = "" } else if (win.folder) win.folder = ""; else Panels.close() }
                else if (e.key === (Lang.rtl ? Qt.Key_Left : Qt.Key_Right)) win.sel = Math.min(n - 1, win.sel + 1)
                else if (e.key === (Lang.rtl ? Qt.Key_Right : Qt.Key_Left)) win.sel = Math.max(0, win.sel - 1)
                else if (e.key === Qt.Key_Down) win.sel = Math.min(n - 1, win.sel + win.cols)
                else if (e.key === Qt.Key_Up) win.sel = Math.max(0, win.sel - win.cols)
                else if (e.key === Qt.Key_PageDown) win.page = Math.min(win.pages - 1, win.page + 1)
                else if (e.key === Qt.Key_PageUp) win.page = Math.max(0, win.page - 1)
                else if (e.key === Qt.Key_Tab) { const g = Apps.groups, i = g.findIndex(x => x.id === win.group); win.group = g[(i + 1) % g.length].id; win.folder = ""; win.sel = 0 }
                else return
                e.accepted = true
            }
        }
        Btn { anchors { left: input.right; leftMargin: 10; verticalCenter: input.verticalCenter } size: 44; round: true; kind: "fill"; icon: "sort"; iconSize: 21
            onClicked: { const p = mapToItem(null, 0, height + 6); Panels.context = { screen: win.screen.name, x: p.x - 150, y: p.y, items: [["name", qsTr("By name"), "sort_by_alpha"], ["recent", qsTr("Last used first"), "history"], ["custom", qsTr("My own order"), "drag_indicator"]].map(o => ({ text: o[1], icon: o[2], on: Config.d.appSort === o[0], run: () => { if (o[0] === "custom" && !Config.d.appOrder.length) Config.d.appOrder = Apps.arranged.map(x => x.id); Config.d.appSort = o[0] } })) } } }
        // an open folder: back, its name, take apart
        Row {
            visible: !!win.opened && !win.query
            anchors { top: input.bottom; topMargin: 18; horizontalCenter: parent.horizontalCenter }
            spacing: 8
            Btn { size: 42; round: true; kind: "fill"; icon: "arrow_back"; onClicked: win.folder = "" }
            Field { width: 260; height: 42; icon: "folder"; text: win.opened?.name ?? ""; onAccepted: t => { Apps.renameFolder(win.folder, t); input.input.forceActiveFocus() } }
            Btn { size: 42; kind: "fill"; text: qsTr("Take apart"); onClicked: { const f = win.folder; win.folder = ""; Apps.ungroup(f) } }
        }
        // categories
        Row {
            id: side
            visible: !win.opened || win.query !== ""
            scale: Math.min(1, (panel.width - 36) / width)
            anchors { top: input.bottom; topMargin: 18; horizontalCenter: parent.horizontalCenter }
            spacing: 2
            Repeater {
                model: Apps.groups
                Rectangle {
                    required property var modelData
                    readonly property bool on: !win.query && win.group === modelData.id
                    width: gr.implicitWidth + 24; height: 42; radius: 21
                    color: on ? Theme.accent : gt.hot ? Theme.hover : "transparent"
                    border.width: on ? 1 : 0; border.color: Qt.lighter(Theme.accent, 1.3)
                    Behavior on color { ColorAnimation { duration: Motion.hover } }
                    Row { id: gr; anchors.centerIn: parent; spacing: 8
                        Icon { name: modelData.icon; size: 19; color: on ? Theme.accentInk : Theme.text; anchors.verticalCenter: parent.verticalCenter }
                        T { text: modelData.name; size: 13.5; weight: 540; color: on ? Theme.accentInk : Theme.text; anchors.verticalCenter: parent.verticalCenter } }
                    Tap { id: gt; anchors.fill: parent; onClicked: { input.text = ""; win.query = ""; win.group = modelData.id; win.folder = ""; win.sel = 0; win.page = 0 } }
                }
            }
        }
        // grid, paged
        Item {
            id: area
            anchors { left: parent.left; right: parent.right; top: side.bottom; bottom: parent.bottom; leftMargin: 44; rightMargin: 44; topMargin: 12; bottomMargin: 52 }
            clip: true
            readonly property real cw: width / win.cols
            readonly property real ch: height / win.rows
            Row {
                LayoutMirroring.enabled: Lang.rtl
                x: Lang.rtl ? win.page * area.width - (width - area.width) : -win.page * area.width
                Behavior on x { NumberAnimation { duration: Motion.slow * 0.8; easing.type: Easing.OutCubic } }
                Repeater {
                    model: win.pages
                    Grid {
                        id: pg
                        required property int index
                        readonly property int no: index
                        width: area.width; height: area.height; columns: win.cols
                        Repeater {
                            model: Math.abs(pg.no - win.page) < 2 ? win.apps.slice(pg.no * win.per, (pg.no + 1) * win.per) : []
                            Item {
                                id: cell
                                required property var modelData
                                required property int index
                                readonly property int at: pg.no * win.per + index
                                readonly property bool cur: win.sel === at && (win.query !== "" || win.sel > 0)
                                width: area.cw; height: area.ch
                                Rectangle { anchors { fill: parent; margins: 6 } radius: 18; color: ct.pressed ? Theme.press : ct.hot || cell.cur ? Theme.hover : "transparent"; border.width: cell.cur ? 1 : 0; border.color: Theme.line; Behavior on color { ColorAnimation { duration: Motion.hover } } }
                                // a folder shows what is in it
                                Rectangle { visible: !!cell.modelData.folder; width: ai.size * 1.12; height: width; radius: width * 0.26; anchors.centerIn: ai; scale: ai.scale; color: Theme.press; border.width: 1; border.color: Theme.line
                                    Grid { anchors.centerIn: parent; columns: 2; spacing: parent.width * 0.07; Repeater { model: cell.modelData.folder ? cell.modelData.apps.slice(0, 4) : []; AppIcon { required property var modelData; size: ai.size * 0.42; name: modelData.icon } } } }
                                // where a dragged program will go
                                Rectangle { visible: win.held !== null && win.over === cell.at && !win.onto; x: Lang.rtl ? parent.width - 4 : 0; y: 14; width: 4; height: parent.height - 28; radius: 2; color: Theme.accent }
                                Rectangle { visible: win.held !== null && win.over === cell.at && win.onto; anchors.centerIn: ai; width: ai.size * 1.4; height: width; radius: width * 0.28; color: Theme.alpha(Theme.accent, 0.3); border.width: 2; border.color: Theme.accent }
                                AppIcon { id: ai; visible: !cell.modelData.folder; opacity: win.held === cell.modelData ? 0.25 : 1; name: cell.modelData.icon ?? ""; size: Math.min(64, parent.height * 0.52); anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - size - 34) / 2; scale: ct.pressed ? 0.92 : ct.hot ? 1.08 : 1; Behavior on scale { NumberAnimation { duration: Motion.hover; easing.type: Easing.OutCubic } } }
                                T { anchors { top: ai.bottom; topMargin: 8; horizontalCenter: parent.horizontalCenter } width: Math.min(implicitWidth, parent.width - 12); text: cell.modelData.folder ? cell.modelData.name : Apps.title(cell.modelData); size: 14; weight: 540; horizontalAlignment: Text.AlignHCenter }
                                Tap {
                                    id: ct; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    property point from
                                    preventStealing: true
                                    onPressed: m => from = Qt.point(m.x, m.y)
                                    onPositionChanged: m => {
                                        if (!(pressedButtons & Qt.LeftButton) || !win.canArrange) return
                                        if (!win.held && Math.hypot(m.x - from.x, m.y - from.y) > 12) win.held = cell.modelData
                                        if (!win.held) return
                                        const p = mapToItem(area, m.x, m.y), g = mapToItem(win.contentItem, m.x, m.y); ghost.x = g.x - ghost.width / 2; ghost.y = g.y - ghost.height / 2; win.aim(p.x, p.y)
                                        const d = p.x < 14 ? (Lang.rtl ? 1 : -1) : p.x > area.width - 14 ? (Lang.rtl ? -1 : 1) : 0; if (d) { flip.d = d; if (!flip.running) flip.start() } else flip.stop()
                                    }
                                    onReleased: if (win.held) { dropped = true; win.drop() }
                                    onCanceled: { win.held = null; flip.stop() }
                                    property bool dropped: false
                                    onEntered: desc.text = cell.modelData.folder ? "" : Lang.rtl && !/[\u0600-\u06ff]/.test(cell.modelData.comment) ? "" : cell.modelData.comment || cell.modelData.genericName || ""
                                    onClicked: m => {
                                        if (dropped) { dropped = false; return }
                                        if (m.button === Qt.LeftButton) return win.run(cell.modelData)
                                        const a = cell.modelData, p = mapToItem(null, m.x, m.y)
                                        if (a.folder) { Panels.context = { screen: win.screen.name, x: p.x, y: p.y, items: [{ text: qsTr("Open"), icon: "folder_open", run: () => win.run(a) }, { text: qsTr("Take apart"), icon: "folder_off", run: () => Apps.ungroup(a.id) }] }; return }
                                        Panels.context = { screen: win.screen.name, x: p.x, y: p.y, items: [
                                            { text: qsTr("Open"), icon: "open_in_new", run: () => win.run(a) },
                                            ...(a.actions ?? []).slice(0, 3).map(x => ({ text: x.name, icon: "chevron_right", run: () => { Panels.close(); x.execute() } })),
                                            { sep: true },
                                            ...(win.opened ? [{ text: qsTr("Take out of the folder"), icon: "folder_off", run: () => Apps.fromFolder(win.folder, a) }] : Config.d.appFolders.slice(0, 5).filter(f => !f.apps.includes(a.id)).map(f => ({ text: qsTr("Put into “%1”").arg(f.name), icon: "folder", run: () => Apps.toFolder(f.id, a) }))),
                                            { text: Config.d.favorites.includes(a.id) ? qsTr("Remove from favorites") : qsTr("Add to favorites"), icon: "favorite", run: () => Config.toggleIn("favorites", a.id) },
                                            { text: Config.d.deskApps.includes(a.id) ? qsTr("Remove from the desktop") : qsTr("Put on the desktop"), icon: "desktop_windows", run: () => { if (!Config.d.deskApps.includes(a.id)) Config.d.deskShow = true; Config.toggleIn("deskApps", a.id) } },
                                            { text: Config.d.dockApps.includes(a.id) ? qsTr("Remove from dock") : qsTr("Keep in dock"), icon: "push_pin", run: () => Config.toggleIn("dockApps", a.id) },
                                            ...(a.id.startsWith("appimage-") ? [{ sep: true }, { text: qsTr("Remove this app"), icon: "delete", danger: true, run: () => { Config.d.dockApps = Config.d.dockApps.filter(x => x !== a.id); Config.d.deskApps = Config.d.deskApps.filter(x => x !== a.id); Quickshell.execDetached(["/usr/lib/sputnik/foreign", "remove", a.id]) } }] : []) ] }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            WheelHandler { property real acc: 0; onWheel: e => { acc += e.angleDelta.y + e.angleDelta.x; if (Math.abs(acc) >= 120) { win.page = Math.max(0, Math.min(win.pages - 1, win.page + (acc < 0 ? 1 : -1))); acc = 0 } } }
            Column { visible: !win.apps.length; anchors.centerIn: parent; spacing: 10
                Icon { name: "search"; size: 44; color: Theme.text2; anchors.horizontalCenter: parent.horizontalCenter }
                T { text: win.query ? qsTr("No app matches “") + win.query + "”" : qsTr("Nothing here yet"); size: 16; dim: true; anchors.horizontalCenter: parent.horizontalCenter }
                Btn { visible: win.query !== ""; text: qsTr("Search in Software"); kind: "fill"; anchors.horizontalCenter: parent.horizontalCenter; onClicked: { const q = win.query; Panels.close(); Actions.app("software", q) } } }
        }
        Row {
            anchors { horizontalCenter: area.horizontalCenter; bottom: parent.bottom; bottomMargin: 30 }
            spacing: 12; visible: win.pages > 1
            Repeater { model: win.pages
                Rectangle { required property int index; width: 10; height: 10; radius: 5; color: win.page === index ? Theme.accent : Theme.text2; opacity: win.page === index ? 1 : 0.45; scale: win.page === index ? 1.1 : 1
                    Tap { anchors.fill: parent; anchors.margins: -6; onClicked: win.page = index } } }
        }
        T { id: desc; anchors { horizontalCenter: area.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 } width: Math.min(implicitWidth, area.width); size: 12; dim: true }
    }
    AppIcon { id: ghost; visible: win.held !== null; z: 99; size: 68; opacity: 0.92; name: win.held ? (win.held.folder ? "folder" : win.held.icon) : ""; scale: win.onto && win.over >= 0 ? 0.8 : 1; Behavior on scale { NumberAnimation { duration: Motion.hover } } }
}
