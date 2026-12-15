import QtQuick
import qs.common
import qs.ui

// Frame around one widget: placement, dragging, resizing, context menu, glass.
Item {
    id: host
    required property var desk
    property var info
    readonly property real u: desk.u
    readonly property var meta: Widgets.meta(info.type)
    readonly property bool bare: info.type === "clock-digital"
    readonly property bool locked: !!info.locked || Config.d.widgetsLocked
    readonly property bool movable: desk.edit && !locked
    property real dw: info.w
    property real dh: info.h
    width: dw * u
    height: dh * u
    readonly property bool rightSide: (info.side === "r") !== Lang.rtl
    readonly property real homeX: rightSide ? desk.width - (info.x + info.w) * u : info.x * u
    readonly property real homeY: info.y * u
    // never outside the screen
    readonly property real boundX: Math.max(8, Math.min(desk.width - width - 8, homeX))
    readonly property real boundY: Math.max(44, Math.min(desk.height - height - 8, homeY))
    x: boundX
    y: boundY
    Behavior on x { enabled: !drag.active; NumberAnimation { duration: Motion.widget * 1.4; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !drag.active; NumberAnimation { duration: Motion.widget * 1.4; easing.type: Easing.OutCubic } }
    Behavior on width { enabled: !rs.pressed; NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
    Behavior on height { enabled: !rs.pressed; NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
    property real appear: 0
    SequentialAnimation on appear { PauseAnimation { duration: Motion.on ? 120 + 45 * Math.max(0, Widgets.current.findIndex(w => w.id === host.info.id)) : 0 } NumberAnimation { from: 0; to: 1; duration: Motion.slow; easing.type: Easing.OutCubic } }
    opacity: appear * (info.opacity ?? 1)
    scale: (0.94 + 0.06 * appear) * (dragArea.pressed && desk.edit ? 1.02 : 1)
    Behavior on scale { enabled: host.appear === 1; NumberAnimation { duration: Motion.hover } }

    Glass { anchors.fill: parent; visible: !host.bare || desk.edit; radius: 20 * u; strength: Config.d.widgetOpacity }
    Loader {
        id: body
        LayoutMirroring.enabled: Lang.rtl
        LayoutMirroring.childrenInherit: true
        width: host.dw; height: host.dh
        scale: host.u
        transformOrigin: Item.TopLeft
        source: "widgets/Wg" + host.info.type.split("-").map(s => s[0].toUpperCase() + s.slice(1)).join("") + ".qml"
        onLoaded: { if ("host" in item) item.host = host }
    }
    function cfg(k, d) { return info.cfg?.[k] ?? d }
    function setCfg(k, v) { const c = Object.assign({}, info.cfg ?? {}); c[k] = v; Widgets.update(info.id, { cfg: c }) }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        enabled: !desk.edit
        onClicked: m => { const p = mapToItem(null, m.x, m.y); host.menu(p.x, p.y) }
    }
    // --- edit mode ---
    MouseArea {
        id: dragArea
        anchors.fill: parent
        visible: desk.edit
        cursorShape: host.locked ? Qt.ArrowCursor : Qt.SizeAllCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        drag.target: host.locked ? null : host
        drag.threshold: 2
        drag.minimumX: 8; drag.maximumX: desk.width - host.width - 8
        drag.minimumY: 44; drag.maximumY: desk.height - host.height - 8
        onClicked: m => { if (m.button === Qt.RightButton) { const p = mapToItem(null, m.x, m.y); host.menu(p.x, p.y) } }
        onReleased: if (!host.locked) host.drop()
        readonly property bool active: drag.active
    }
    readonly property alias drag: dragArea.drag
    function drop() {
        const s = Config.d.snapWidgets ? 18 : 1
        const right = host.x + host.width / 2 > desk.width / 2
        let dx = right ? (desk.width - host.x - host.width) / u : host.x / u, dy = host.y / u
        dx = Math.round((dx - 40) / s) * s + 40; dy = Math.round((dy - 92) / s) * s + 92
        Widgets.update(info.id, { side: right !== Lang.rtl ? "r" : "l", x: dx, y: dy })
        host.x = Qt.binding(() => host.boundX); host.y = Qt.binding(() => host.boundY)
    }
    Rectangle { visible: desk.edit; anchors.fill: parent; radius: 20 * u; color: "transparent"; border.width: 2; border.color: Theme.alpha(Theme.accent, dragArea.containsMouse || dragArea.pressed ? 0.95 : 0.45) }
    Rectangle { visible: desk.edit && host.locked; x: -9; y: -9; width: 26; height: 26; radius: 13; color: Theme.elevated; border.width: 1; border.color: Theme.line; Icon { anchors.centerIn: parent; name: "lock"; size: 14 } }
    Rectangle {
        visible: host.movable
        x: -9; y: -9; width: 26; height: 26; radius: 13; color: Theme.error
        Icon { anchors.centerIn: parent; name: "close"; size: 15; color: "#fff" }
        Tap { anchors.fill: parent; onClicked: Widgets.remove(host.info.id) }
    }
    Rectangle {
        visible: host.movable
        anchors { right: parent.right; bottom: parent.bottom; margins: -7 }
        width: 24; height: 24; radius: 12; color: "#ffffff"
        Icon { anchors.centerIn: parent; name: "open_in_full"; size: 13; color: "#20304c"; rotation: 90 }
        MouseArea {
            id: rs
            anchors.fill: parent; anchors.margins: -6
            cursorShape: Qt.SizeFDiagCursor
            property point start; property size from
            onPressed: m => { start = mapToItem(null, m.x, m.y); from = Qt.size(host.dw, host.dh) }
            onPositionChanged: m => {
                const p = mapToItem(null, m.x, m.y), s = Config.d.snapWidgets ? 18 : 1
                const k = host.info.side === "r" ? 1 : 1
                host.dw = Math.max(170, Math.min(900, from.width + Math.round((p.x - start.x) * k / host.u / s) * s))
                host.dh = Math.max(100, Math.min(800, from.height + Math.round((p.y - start.y) / host.u / s) * s))
            }
            onReleased: { const dx = host.rightSide ? (desk.width - host.x - host.width) / host.u : host.info.x; Widgets.update(host.info.id, { w: host.dw, h: host.dh, x: Math.max(0, dx) }) }
        }
    }
    function size(f) { Widgets.update(info.id, { w: Math.round(meta.w * f), h: Math.round(meta.h * f) }) }
    function menu(x, y) {
        const extra = body.item && body.item.menuItems ? body.item.menuItems() : []
        Panels.context = { screen: desk.screen.name, x: x, y: y, items: [ ...extra, ...(extra.length ? [{ sep: true }] : []),
            { text: qsTr("Small"), icon: "crop_square", run: () => size(0.82) }, { text: qsTr("Medium"), icon: "crop_square", run: () => size(1) }, { text: qsTr("Large"), icon: "crop_square", run: () => size(1.22) },
            { sep: true },
            ...[1, 0.8, 0.6, 0.4].map(o => ({ text: qsTr("Opacity %1").arg(Math.round(o * 100) + "%"), icon: "opacity", on: Math.abs((info.opacity ?? 1) - o) < 0.06, run: () => Widgets.update(info.id, { opacity: o }) })),
            { sep: true }, { text: info.locked ? qsTr("Unlock") : qsTr("Lock in place"), icon: info.locked ? "lock_open" : "lock", run: () => Widgets.update(info.id, { locked: !info.locked }) },
            { text: qsTr("Edit desktop"), icon: "widgets", run: () => Panels.editing = true },
            ...(host.locked ? [] : [{ text: qsTr("Remove widget"), icon: "delete", danger: true, run: () => Widgets.remove(info.id) }]) ] }
    }
}
