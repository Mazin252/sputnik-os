import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.ui

// Orbit Shelf: collect files here, then drag or copy them somewhere. Originals stay where they are until you act.
Popup {
    name: "shelf"
    pw: 520; ph: 360
    anchors { top: true; right: !Lang.rtl; left: Lang.rtl }
    margins { top: 10; right: 12; left: 12 }
    content: Item {
        id: root
        property string done: ""
        Row { anchors.left: parent.left; anchors.leftMargin: 20; y: 16; spacing: 10; Icon { name: "inventory_2"; size: 22; anchors.verticalCenter: parent.verticalCenter } T { text: qsTr("Orbit Shelf"); size: 17; weight: 640; height: 32 } }
        Row { anchors { right: parent.right; rightMargin: 14 } y: 14; spacing: 6
            Btn { text: qsTr("Copy here…"); kind: "fill"; enabled: Local.d.shelf.length > 0; onClicked: { act.mode = "copy"; pick.running = true } }
            Btn { text: qsTr("Move here…"); kind: "fill"; enabled: Local.d.shelf.length > 0; onClicked: { act.mode = "move"; pick.running = true } }
            Btn { text: qsTr("Empty"); kind: "fill"; enabled: Local.d.shelf.length > 0; onClicked: Local.d.shelf = [] } }
        Process { id: pick; command: ["/usr/lib/sputnik/pick-file", "folder"]; stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) { act.command = act.mode === "copy" ? ["cp", "-an", "--", ...Local.d.shelf, p] : ["mv", "-n", "--", ...Local.d.shelf, p]; act.running = true } } } }
        Process { id: act; property string mode: "copy"; stderr: StdioCollector { id: er }
            onExited: code => { root.done = code === 0 ? (mode === "copy" ? qsTr("Copied. Files that already existed there were kept.") : qsTr("Moved.")) : er.text.trim().split("\n")[0]; if (code === 0 && mode === "move") Local.d.shelf = [] } }
        GridView {
            id: gv
            anchors { fill: parent; topMargin: 62; margins: 14; bottomMargin: 40 }
            cellWidth: 122; cellHeight: 112; clip: true; model: Local.d.shelf
            delegate: Item {
                id: it
                required property string modelData
                readonly property bool pic: /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(modelData)
                width: 116; height: 106
                Rectangle { anchors.fill: parent; radius: 14; color: st.hot ? Theme.hover : Theme.fill }
                Round { visible: it.pic; anchors.left: parent.left; anchors.leftMargin: 18; y: 10; width: 80; height: 60; radius: 10; source: it.pic ? "file://" + it.modelData : "" }
                Icon { visible: !it.pic; anchors.horizontalCenter: parent.horizontalCenter; y: 18; size: 44; name: it.modelData.endsWith("/") || !/\.[^\/]+$/.test(it.modelData) ? "folder" : "description" }
                T { anchors.left: parent.left; anchors.leftMargin: 6; y: 78; width: parent.width - 12; text: it.modelData.replace(/\/$/, "").split("/").pop(); size: 11; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle }
                Tap { id: st; anchors.fill: parent; onDoubleClicked: Apps.run(["xdg-open", it.modelData]); drag.target: ghost }
                Item { id: ghost; Drag.active: st.drag.active; Drag.dragType: Drag.Automatic; Drag.mimeData: ({ "text/uri-list": "file://" + encodeURI(it.modelData) }); Drag.supportedActions: Qt.CopyAction }
                Btn { visible: st.hot || hot; anchors { right: parent.right; top: parent.top; margins: 2 } size: 24; round: true; icon: "close"; kind: "fill"; onClicked: Local.shelfRemove(it.modelData) }
            }
        }
        Column { visible: !Local.d.shelf.length; anchors.centerIn: gv; spacing: 8
            Icon { name: "inventory_2"; size: 48; color: Theme.text2; opacity: 0.6; anchors.horizontalCenter: parent.horizontalCenter } T { text: qsTr("Drop files here or on the desktop"); size: 14; dim: true } }
        T { anchors { left: parent.left; bottom: parent.bottom; margins: 14; leftMargin: 20 } text: root.done || (Local.d.shelf.length ? qsTr("Files stay in their folders until you copy or move them") : ""); size: 12; dim: true; width: parent.width - 40 }
        DropArea { anchors.fill: parent; z: -1; keys: ["text/uri-list"]; onDropped: d => { Local.shelfAdd(d.urls); d.accept(Qt.CopyAction) } }
    }
}
