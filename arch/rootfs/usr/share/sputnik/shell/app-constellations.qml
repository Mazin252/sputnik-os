//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Shapes
import qs.common
import qs.ui

// Workspace Constellations: a map of the apps, files, sites, notes and commands that belong to one project.
ShellRoot {
    id: shell
    property string cur: Local.d.constellations[0]?.id ?? ""
    readonly property var con: Local.d.constellations.find(c => c.id === cur) ?? null
    function save(patch) { Local.d.constellations = Local.d.constellations.map(c => c.id === cur ? Object.assign({}, c, patch) : c) }
    function create(name) { const id = "c" + Date.now(); Local.d.constellations = [...Local.d.constellations, { id: id, name: name, nodes: [], workspace: 0 }]; cur = id }
    function add(kind, label, value) { const n = con.nodes.length, a = n * 2.4, r = 110 + n * 14; save({ nodes: [...con.nodes, { kind: kind, label: label, value: value, x: 0.5 + Math.cos(a) * r / 800, y: 0.5 + Math.sin(a) * r / 560 }] }) }
    function open(n) { if (n.kind === "app") Apps.launch(Apps.byId(n.value)); else if (n.kind === "web") Apps.run(["firefox", n.value]); else if (n.kind === "terminal") Apps.run(["xfce4-terminal", "--working-directory=" + n.value]); else if (n.kind === "workspace") Hypr.go(parseInt(n.value)); else if (n.kind === "file") Apps.run(["xdg-open", n.value]) }
    readonly property var look: ({ app: ["apps", "#7c8cff"], file: ["description", "#58b7f7"], folder: ["folder", "#58b7f7"], web: ["language", "#34c88a"], note: ["edit", "#f5b942"], terminal: ["terminal", "#c792ff"], workspace: ["workspaces", "#ff7a8a"] })
    Process { id: pick; property string kind: "file"; command: ["/usr/lib/sputnik/pick-file", kind === "terminal" ? "folder" : "any"]; stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) shell.add(pick.kind, p.split("/").pop(), p) } } }
    AppWindow {
        name: qsTr("Constellations"); iconName: "sputnik-constellations"; w: 1060; h: 700
        pages: [{ id: "m", name: "Constellations", icon: "hub", page: m }]
        Component { id: m; Item {
            id: root
            property string asking: ""
            Row { id: tabs; x: 20; spacing: 8
                Repeater { model: Local.d.constellations; Btn { required property var modelData; text: modelData.name; kind: "fill"; checked: shell.cur === modelData.id; onClicked: shell.cur = modelData.id } }
                Field { id: nn; width: 190; height: 34; icon: "add"; hint: qsTr("New constellation"); onAccepted: t => { if (t.trim()) { shell.create(t.trim()); text = "" } } } }
            Row { visible: shell.con !== null; anchors { right: parent.right; rightMargin: 20 } spacing: 8
                Btn { text: qsTr("Open everything"); icon: "rocket_launch"; kind: "accent"; onClicked: { for (const n of shell.con.nodes) if (n.kind !== "note" && n.kind !== "workspace") shell.open(n) } }
                Btn { property bool sure: false; icon: "delete"; text: sure ? qsTr("Really?") : ""; onClicked: { if (!sure) { sure = true; return } Local.d.constellations = Local.d.constellations.filter(c => c.id !== shell.cur); shell.cur = Local.d.constellations[0]?.id ?? "" } } }
            Card { id: map; anchors { fill: parent; topMargin: 48; leftMargin: 20; rightMargin: 20; bottomMargin: 76 } clip: true; color: Theme.alpha(Theme.background, 0.55)
                Repeater { model: 70; Rectangle { required property int index; x: (index * 7919 % 997) / 997 * map.width; y: (index * 6271 % 991) / 991 * map.height; width: 1 + index % 3 * 0.6; height: width; radius: 1; color: "#fff"; opacity: 0.12 + index % 5 * 0.09 } }
                Repeater { model: shell.con?.nodes ?? []
                    Shape { required property var modelData; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; ShapePath { strokeWidth: 1.2; strokeColor: Theme.alpha(Qt.color(shell.look[modelData.kind][1]), 0.5); fillColor: "transparent"; startX: map.width / 2; startY: map.height / 2; PathLine { x: modelData.x * map.width; y: modelData.y * map.height } } } }
                Rectangle { visible: shell.con !== null; anchors.centerIn: parent; width: 92; height: 92; radius: 46; color: Theme.alpha(Theme.accent, 0.28); border.width: 1.5; border.color: Theme.accent; Star { dim: 40; anchors.horizontalCenter: parent.horizontalCenter; y: 14 } T { anchors.horizontalCenter: parent.horizontalCenter; y: 60; width: 84; text: shell.con?.name ?? ""; size: 11; weight: 620; horizontalAlignment: Text.AlignHCenter } }
                Repeater { model: shell.con?.nodes ?? []
                    Item { id: nd; required property var modelData; required property int index; x: modelData.x * map.width - width / 2; y: modelData.y * map.height - height / 2; width: 112; height: 84
                        Rectangle { id: dot; anchors.horizontalCenter: parent.horizontalCenter; width: 52; height: 52; radius: 26; color: Theme.alpha(Qt.color(shell.look[nd.modelData.kind][1]), 0.28); border.width: 1.5; border.color: shell.look[nd.modelData.kind][1]; scale: dm.containsMouse ? 1.1 : 1; Behavior on scale { NumberAnimation { duration: Motion.hover } }
                            AppIcon { visible: nd.modelData.kind === "app"; anchors.centerIn: parent; size: 30; name: Apps.byId(nd.modelData.value)?.icon ?? "" } Icon { visible: nd.modelData.kind !== "app"; anchors.centerIn: parent; size: 24; name: shell.look[nd.modelData.kind][0] } }
                        T { anchors.horizontalCenter: parent.horizontalCenter; y: 57; width: parent.width; text: nd.modelData.label; size: 12; weight: 540; horizontalAlignment: Text.AlignHCenter; maximumLineCount: nd.modelData.kind === "note" ? 2 : 1; wrapMode: Text.Wrap }
                        MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; drag.target: nd; drag.threshold: 4; cursorShape: Qt.PointingHandCursor; onDoubleClicked: shell.open(nd.modelData)
                            onReleased: if (drag.active) { const k = nd.index, px = Math.max(0.06, Math.min(0.94, (nd.x + nd.width / 2) / map.width)), py = Math.max(0.1, Math.min(0.9, (nd.y + nd.height / 2) / map.height)); shell.save({ nodes: shell.con.nodes.map((n, i) => i === k ? Object.assign({}, n, { x: px, y: py }) : n) }) } }
                        Btn { visible: dm.containsMouse || hot; anchors { right: dot.right; top: parent.top; margins: -8 } size: 24; round: true; icon: "close"; kind: "fill"; onClicked: shell.save({ nodes: shell.con.nodes.filter((n, i) => i !== nd.index) }) } } }
                Column { visible: shell.con === null; anchors.centerIn: parent; spacing: 12; Icon { name: "hub"; size: 60; color: Theme.text2; anchors.horizontalCenter: parent.horizontalCenter } T { text: qsTr("Name a constellation to start"); size: 17; weight: 600; anchors.horizontalCenter: parent.horizontalCenter } T { text: qsTr("Collect the apps, files and links of one project, then open them together"); size: 13; dim: true } }
            }
            Row { visible: shell.con !== null && root.asking === ""; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 } spacing: 8
                Repeater { model: [["app", qsTr("App"), "apps"], ["file", qsTr("File"), "description"], ["web", qsTr("Website"), "language"], ["note", qsTr("Note"), "edit"], ["terminal", qsTr("Terminal here"), "terminal"], ["workspace", qsTr("This workspace"), "workspaces"]]; Btn { required property var modelData; text: modelData[1]; icon: modelData[2]; kind: "fill"; size: 38; onClicked: { if (modelData[0] === "file" || modelData[0] === "terminal") { pick.kind = modelData[0]; pick.running = true } else if (modelData[0] === "workspace") shell.add("workspace", qsTr("Workspace ") + Hypr.workspace, String(Hypr.workspace)); else root.asking = modelData[0] } } } }
            Row { visible: root.asking === "web" || root.asking === "note"; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 } spacing: 8
                Field { id: af; width: 420; hint: root.asking === "web" ? "https://…" : qsTr("Write a short note"); onAccepted: t => { if (t) { if (root.asking === "web") { const u = /^https?:/.test(t) ? t : "https://" + t; shell.add("web", u.replace(/^https?:\/\//, "").split("/")[0], u) } else shell.add("note", t, t) } text = ""; root.asking = "" } onVisibleChanged: if (visible) input.forceActiveFocus() } Btn { text: "Cancel"; kind: "fill"; size: 38; onClicked: root.asking = "" } }
            Card { visible: root.asking === "app"; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 } height: 92; color: Theme.alpha(Theme.elevated, 0.95)
                ListView { anchors { fill: parent; margins: 10 } orientation: ListView.Horizontal; spacing: 6; clip: true; model: Apps.all; delegate: Item { required property var modelData; width: 84; height: 72; AppIcon { size: 38; name: modelData.icon; anchors.horizontalCenter: parent.horizontalCenter; y: 4 } T { y: 48; width: parent.width; text: Apps.title(modelData); size: 11; horizontalAlignment: Text.AlignHCenter } Tap { anchors.fill: parent; onClicked: { shell.add("app", Apps.title(modelData), modelData.id); root.asking = "" } } } } }
        } }
    }
}
