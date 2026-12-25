import QtQuick
import qs.common

// Chooses the square of a picture that is kept: drag to move, wheel or `zoom` to enlarge. The result is in the picture's pixels.
Item {
    id: root
    property alias source: im.source
    property real zoom: 1
    readonly property bool ready: im.status === Image.Ready
    readonly property real k: ready ? Math.max(width / im.implicitWidth, height / im.implicitHeight) * zoom : 1
    property real cx: 0.5                   // the middle of the square, 0..1 of the picture
    property real cy: 0.5
    readonly property real mx: clampTo(cx, im.implicitWidth)
    readonly property real my: clampTo(cy, im.implicitHeight)
    readonly property int side: Math.floor(width / k)
    readonly property int atX: Math.max(0, Math.floor(mx * im.implicitWidth - side / 2))
    readonly property int atY: Math.max(0, Math.floor(my * im.implicitHeight - side / 2))
    function clampTo(c, len) { const h = len > 0 ? width / k / 2 / len : 0.5; return h >= 0.5 ? 0.5 : Math.max(h, Math.min(1 - h, c)) }
    onSourceChanged: { cx = cy = 0.5; zoom = 1 }
    clip: true
    Rectangle { anchors.fill: parent; color: "#000" }
    Image { id: im; asynchronous: true; cache: false; mipmap: true; width: implicitWidth * root.k; height: implicitHeight * root.k; x: root.width / 2 - root.mx * width; y: root.height / 2 - root.my * height }
    Canvas { anchors.fill: parent; onPaint: { const c = getContext("2d"); c.reset(); c.fillStyle = "rgba(0,8,20,0.62)"; c.fillRect(0, 0, width, height); c.globalCompositeOperation = "destination-out"; c.beginPath(); c.arc(width / 2, height / 2, width / 2 - 3, 0, 7); c.fillStyle = "#000"; c.fill()
        c.globalCompositeOperation = "source-over"; c.lineWidth = 2; c.strokeStyle = "rgba(255,255,255,0.85)"; c.beginPath(); c.arc(width / 2, height / 2, width / 2 - 3, 0, 7); c.stroke() } }
    MouseArea { anchors.fill: parent; cursorShape: Qt.SizeAllCursor; property point last
        onPressed: m => last = Qt.point(m.x, m.y)
        onPositionChanged: m => { root.cx = root.mx - (m.x - last.x) / im.width; root.cy = root.my - (m.y - last.y) / im.height; last = Qt.point(m.x, m.y) }
        onWheel: w => root.zoom = Math.max(1, Math.min(4, root.zoom * (w.angleDelta.y > 0 ? 1.1 : 0.91))) }
}
