import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.ui

Item {
    id: root
    property var host
    readonly property string path: host ? host.cfg("path", Local.d.cardImage) : Local.d.cardImage
    function menuItems() { return [{ text: qsTr("Choose image…"), icon: "image", run: () => pick.running = true }] }
    Process {
        id: pick
        command: ["/usr/lib/sputnik/pick-file", "image"]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) root.host.setCfg("path", p) } }
    }
    Round { anchors { fill: parent; margins: 1 } radius: 19; source: root.path ? "file://" + root.path : ""
        Column { anchors.centerIn: parent; visible: parent.status === 3 || !root.path; spacing: 6; Icon { name: "image"; size: 40; color: Theme.text2; anchors.horizontalCenter: parent.horizontalCenter } T { text: qsTr("Right-click to choose an image"); dim: true } } }
    DropArea { anchors.fill: parent; keys: ["text/uri-list"]; onDropped: d => { const p = decodeURIComponent(String(d.urls[0]).replace("file://", "")); if (/\.(png|jpe?g|webp|gif|bmp)$/i.test(p)) { root.host.setCfg("path", p); d.accept(Qt.CopyAction) } } }
}
