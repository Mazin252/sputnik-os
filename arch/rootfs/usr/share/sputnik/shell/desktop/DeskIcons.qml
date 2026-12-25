import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.common
import qs.ui

// Icons on the desktop: programs the user put here and the files of the Desktop folder. A grid; an icon without a chosen place
// takes the first cell that no widget covers. Double click opens, dragging moves.
Item {
    id: root
    required property var desk
    readonly property real u: Math.max(0.85, desk.u)
    readonly property real cw: (Config.d.deskSize + 52) * u
    readonly property real ch: (Config.d.deskSize + 50) * u
    readonly property real x0: 14
    readonly property real y0: 48
    readonly property int cols: Math.max(1, Math.floor((width - 2 * x0) / cw))
    readonly property int rows: Math.max(1, Math.floor((height - y0 - (Config.d.dockEdge === "bottom" ? 96 : 14)) / ch))
    property string sel: ""
    property string folder: ""
    property int stamp: 0
    Process { running: Config.d.deskShow; command: ["/usr/lib/sputnik/desk", "dir"]; stdout: StdioCollector { onStreamFinished: root.folder = text.trim() } }
    FolderListModel { id: fm; folder: root.folder && Config.d.deskFiles ? "file://" + encodeURI(root.folder) : ""; showDirsFirst: true; showHidden: false; nameFilters: ["*"]
        onCountChanged: later.restart(); onStatusChanged: later.restart(); onDataChanged: later.restart() }
    Timer { id: later; interval: 60; onTriggered: root.stamp++ }
    readonly property var kinds: ({ pdf: "application-pdf", zip: "package-x-generic", tar: "package-x-generic", gz: "package-x-generic", "7z": "package-x-generic", rar: "package-x-generic", mp3: "audio-x-generic", ogg: "audio-x-generic", flac: "audio-x-generic", wav: "audio-x-generic", m4a: "audio-x-generic", mp4: "video-x-generic", mkv: "video-x-generic", webm: "video-x-generic", mov: "video-x-generic", avi: "video-x-generic", doc: "x-office-document", docx: "x-office-document", odt: "x-office-document", xls: "x-office-spreadsheet", xlsx: "x-office-spreadsheet", ods: "x-office-spreadsheet", ppt: "x-office-presentation", pptx: "x-office-presentation", odp: "x-office-presentation", html: "text-html", sh: "text-x-script", exe: "application-x-executable", appimage: "application-x-executable" })
    readonly property var entries: {
        stamp
        const l = []
        for (const id of Config.d.deskApps) { const e = Apps.byId(id); if (e) l.push({ key: "app:" + id, app: e, name: Apps.title(e), icon: e.icon, picture: "" }) }
        if (Config.d.deskFiles && root.folder && fm.status === FolderListModel.Ready) for (let i = 0; i < Math.min(fm.count, 200); i++) {
            const n = fm.get(i, "fileName"), p = fm.get(i, "filePath"), dir = fm.get(i, "fileIsDir"), x = n.includes(".") ? n.split(".").pop().toLowerCase() : ""
            const e = x === "desktop" ? Apps.byId(n.slice(0, -8)) : null
            l.push({ key: "file:" + n, path: p, dir: dir, name: e ? Apps.title(e) : n, icon: e ? e.icon : dir ? "folder" : kinds[x] ?? "text-x-generic", picture: ["png", "jpg", "jpeg", "webp", "gif", "bmp"].includes(x) && fm.get(i, "fileSize") < 30000000 ? p : "" })
        }
        return l
    }
    // cells covered by widgets
    readonly property var covered: {
        const c = {}; if (!Config.d.showWidgets) return c
        for (const w of Widgets.current) {
            const right = (w.side === "r") !== Lang.rtl, x = right ? width - (w.x + w.w) * desk.u : w.x * desk.u, y = w.y * desk.u
            for (let i = Math.max(0, Math.floor((x - x0) / cw)); i <= Math.min(cols - 1, Math.floor((x + w.w * desk.u - x0) / cw)); i++)
                for (let j = Math.max(0, Math.floor((y - y0) / ch)); j <= Math.min(rows - 1, Math.floor((y + w.h * desk.u - y0) / ch)); j++) c[i + "," + j] = true
        }
        return c
    }
    readonly property var cells: {
        const used = {}, out = {}, wait = []
        for (const e of entries) { const p = Config.d.deskPlaces[e.key]
            if (p && p[0] < cols && p[1] < rows && !used[p[0] + "," + p[1]]) { used[p[0] + "," + p[1]] = true; out[e.key] = p } else wait.push(e.key) }
        let i = 0
        for (const pass of [covered, {}]) for (let c = 0; c < cols && i < wait.length; c++) for (let r = 0; r < rows && i < wait.length; r++) {
            const at = Lang.rtl ? cols - 1 - c : c, k = at + "," + r; if (used[k] || pass[k]) continue
            used[k] = true; out[wait[i++]] = [at, r] }
        return out
    }
    function put(key, x, y) {
        const c = Math.max(0, Math.min(cols - 1, Math.round((x - x0) / cw))), r = Math.max(0, Math.min(rows - 1, Math.round((y - y0) / ch)))
        const m = {}, live = {}; for (const e of entries) { live[e.key] = true; if (cells[e.key]) m[e.key] = cells[e.key] }      // everybody else stays where they are now
        const there = Object.keys(m).find(k => k !== key && m[k][0] === c && m[k][1] === r)
        if (there) m[there] = m[key]                                                                               // onto another icon: they change places
        m[key] = [c, r]; Config.d.deskPlaces = m
    }
    function open(e) { if (e.app) Apps.launch(e.app); else if (e.path.endsWith(".desktop")) Apps.run(["gtk-launch", e.path]); else Apps.run(["/usr/lib/sputnik/open", e.path]) }
    function menu(e, x, y) {
        Panels.close(); sel = e.key
        Panels.context = { screen: desk.screen.name, x: x, y: y, items: e.app ? [
            { text: qsTr("Open"), icon: "open_in_new", run: () => open(e) },
            { text: Config.d.dockApps.includes(e.app.id) ? qsTr("Remove from dock") : qsTr("Keep in dock"), icon: "push_pin", run: () => Config.toggleIn("dockApps", e.app.id) },
            { sep: true }, { text: qsTr("Remove from the desktop"), icon: "close", run: () => Config.toggleIn("deskApps", e.app.id) } ] : [
            { text: qsTr("Open"), icon: "open_in_new", run: () => open(e) },
            { text: qsTr("Show in Files"), icon: "folder_open", run: () => Apps.run(["thunar", root.folder]) },
            { text: qsTr("Rename"), icon: "edit", run: () => naming = e.key },
            { sep: true }, { text: qsTr("Move to the trash"), icon: "delete", danger: true, run: () => Quickshell.execDetached(["/usr/lib/sputnik/desk", "trash", e.path]) } ] }
    }
    property string naming: ""
    Repeater {
        model: ScriptModel { values: root.entries; objectProp: "key" }
        Item {
            id: ic
            required property var modelData
            readonly property var at: root.cells[modelData.key] ?? [0, 0]
            readonly property bool on: root.sel === modelData.key
            width: root.cw; height: root.ch
            x: root.x0 + at[0] * root.cw; y: root.y0 + at[1] * root.ch
            z: mv.drag.active ? 9 : 0
            Behavior on x { enabled: !mv.drag.active && Motion.on; NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: !mv.drag.active && Motion.on; NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
            Rectangle { anchors { fill: parent; margins: 3 } radius: 12; color: ic.on ? Theme.alpha(Theme.accent, 0.34) : mv.containsMouse ? "#24ffffff" : "transparent"; border.width: ic.on ? 1 : 0; border.color: Theme.alpha(Theme.accent, 0.8) }
            readonly property real s: Config.d.deskSize * root.u
            AppIcon { visible: !pic.visible; name: ic.modelData.icon ?? ""; size: ic.s; anchors.horizontalCenter: parent.horizontalCenter; y: 8 }
            Round { id: pic; visible: ic.modelData.picture !== "" && status === Image.Ready; source: ic.modelData.picture ? "file://" + encodeURI(ic.modelData.picture) : ""; px: Math.ceil(ic.s * 1.5); width: ic.s; height: ic.s; radius: 9; anchors.horizontalCenter: parent.horizontalCenter; y: 8 }
            T { visible: root.naming !== ic.modelData.key; anchors.horizontalCenter: parent.horizontalCenter; y: ic.s + 13; width: Math.min(implicitWidth, parent.width - 10); text: ic.modelData.name; size: 12; weight: 560; color: "#ffffff"; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.95; style: Text.Outline; styleColor: "#90000814" }
            MouseArea {
                id: mv
                anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
                drag.target: ic; drag.threshold: 8
                onPressed: root.sel = ic.modelData.key
                onClicked: m => { if (m.button === Qt.RightButton) { const p = mapToItem(null, m.x, m.y); root.menu(ic.modelData, p.x, p.y) } }
                onDoubleClicked: m => { if (m.button === Qt.LeftButton) root.open(ic.modelData) }
                onReleased: if (drag.active) { const x = ic.x, y = ic.y; ic.x = Qt.binding(() => root.x0 + ic.at[0] * root.cw); ic.y = Qt.binding(() => root.y0 + ic.at[1] * root.ch); root.put(ic.modelData.key, x, y) }
            }
            Loader { active: root.naming === ic.modelData.key; anchors.horizontalCenter: parent.horizontalCenter; y: ic.s + 10; width: Math.max(150, parent.width)
                sourceComponent: Field { height: 32; radius: 9; color: Theme.alpha(Theme.surface, 0.94); text: ic.modelData.name; Component.onCompleted: { input.forceActiveFocus(); input.selectAll() }
                    onAccepted: t => { root.naming = ""; if (t.trim() && t !== ic.modelData.name) Quickshell.execDetached(["/usr/lib/sputnik/desk", "rename", ic.modelData.path, t.trim()]) }
                    input.Keys.onEscapePressed: root.naming = "" } }
        }
    }
}
