import QtQuick
import Quickshell
import qs.common
import qs.ui

// Clipboard history (Super + V). Enter or a click pastes; Delete removes; Ctrl + P pins.
Popup {
    id: pop
    name: "clipboard"
    pw: 470
    ph: 560
    anchors { bottom: true }
    margins.bottom: 24
    content: Item {
        id: root
        property string q: ""
        property int sel: 0
        readonly property var list: Clip.find(q)
        onListChanged: sel = Math.max(0, Math.min(sel, list.length - 1))
        Row { anchors.left: parent.left; anchors.leftMargin: 18; y: 15; spacing: 10; Icon { name: "content_paste"; size: 20; anchors.verticalCenter: parent.verticalCenter } T { text: qsTr("Clipboard"); size: 16; weight: 640; anchors.verticalCenter: parent.verticalCenter } }
        Row { anchors { right: parent.right; rightMargin: 14 } y: 10; spacing: 4
            Btn { size: 32; icon: "tune"; round: true; onClicked: { Panels.close(); Actions.app("settings", "clipboard") } }
            Btn { size: 32; icon: "delete_sweep"; text: qsTr("Clear all"); enabled: Clip.all.some(e => !e.pinned); onClicked: Clip.clear() } }
        Field {
            anchors.left: parent.left; anchors.leftMargin: 14; y: 52; width: parent.width - 28; icon: "search"; hint: qsTr("Search what you copied")
            onEdited: t => { root.q = t; root.sel = 0 }
            onAccepted: if (root.list[root.sel]) Clip.paste(root.list[root.sel])
            Component.onCompleted: input.forceActiveFocus()
            input.Keys.onPressed: e => {
                const x = root.list[root.sel]
                if (e.key === Qt.Key_Down) root.sel = Math.min(root.list.length - 1, root.sel + 1)
                else if (e.key === Qt.Key_Up) root.sel = Math.max(0, root.sel - 1)
                else if (e.key === Qt.Key_Escape) Panels.close()
                else if (e.key === Qt.Key_Delete && x && input.cursorPosition === input.length) Clip.drop(x)
                else if (e.key === Qt.Key_P && (e.modifiers & Qt.ControlModifier) && x) Clip.pin(x)
                else return
                e.accepted = true; lv.positionViewAtIndex(root.sel, ListView.Contain)
            }
        }
        Column { visible: root.list.length === 0; anchors.centerIn: parent; spacing: 8; width: parent.width - 80
            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "content_paste"; size: 44; color: Theme.text2 }
            T { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; dim: true; size: 14
                text: !Config.d.clipHistory ? qsTr("Clipboard history is switched off") : root.q ? qsTr("Nothing found") : qsTr("What you copy appears here") } }
        ListView {
            id: lv
            anchors { fill: parent; topMargin: 100; leftMargin: 14; rightMargin: 14; bottomMargin: 12 }
            clip: true; spacing: 7; boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: root.list; objectProp: "id" }
            remove: Transition { enabled: Motion.on; NumberAnimation { property: "opacity"; to: 0; duration: Motion.popupOut } }
            displaced: Transition { enabled: Motion.on; NumberAnimation { property: "y"; duration: Motion.widget; easing.type: Easing.OutCubic } }
            delegate: Rectangle {
                id: d
                required property var modelData
                required property int index
                readonly property var e: modelData
                readonly property bool on: root.sel === index
                width: lv.width; height: e.kind === "image" ? 118 : Math.max(58, body.implicitHeight + 34); radius: 13
                color: on ? Theme.alpha(Theme.accent, 0.34) : tp.hot ? Theme.hover : Theme.fill
                border.width: 1; border.color: on ? Theme.alpha(Theme.accent, 0.9) : Theme.alpha(Theme.line, 0.2)
                Behavior on color { ColorAnimation { duration: Motion.hover } }
                Tap { id: tp; anchors.fill: parent; onClicked: Clip.paste(d.e) }
                Round { visible: d.e.kind === "image"; anchors.left: parent.left; anchors.leftMargin: 12; y: 10; width: Math.min(230, parent.width - 120); height: 78; radius: 9; source: d.e.kind === "image" ? "file://" + Clip.path(d.e) : ""; px: 460 }
                Icon { visible: d.e.kind === "files"; anchors.left: parent.left; anchors.leftMargin: 14; y: 14; name: d.e.files.length > 1 ? "file_copy" : "description"; size: 24; color: Theme.text2 }
                T { id: body; visible: d.e.kind !== "image"; anchors.left: parent.left; anchors.leftMargin: d.e.kind === "files" ? 50 : 14; y: 10; width: parent.width - (d.e.kind === "files" ? 50 : 14) - 84
                    text: d.e.kind === "files" ? d.e.files.map(x => x.split("/").pop()).slice(0, 3).join("\n") + (d.e.files.length > 3 ? "\n…" : "") : d.e.text
                    size: 13; wrapMode: Text.Wrap; maximumLineCount: 3; textFormat: Text.PlainText }
                T { anchors.left: parent.left; anchors.leftMargin: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; size: 11; dim: true
                    text: Notifs.ago(d.e.time) + (d.e.kind === "image" && d.e.text ? "  ·  " + d.e.text.replace(" x ", " × ") : d.e.files.length > 1 ? "  ·  " + qsTr("%1 files").arg(d.e.files.length) : "") }
                Row { anchors { right: parent.right; rightMargin: 8 } y: 8; spacing: 2; opacity: d.on || tp.hot || pn.hot || dl.hot || d.e.pinned ? 1 : 0
                    Btn { id: pn; size: 30; round: true; icon: "push_pin"; tint: d.e.pinned ? Theme.accent : Theme.text2; onClicked: Clip.pin(d.e) }
                    Btn { id: dl; size: 30; round: true; icon: "close"; tint: Theme.text2; onClicked: Clip.drop(d.e) } }
            }
        }
    }
}
