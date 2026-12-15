import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    required property var dock
    property var app: null
    property bool special: false
    property string label: app?.entry ? Apps.title(app.entry) : (app?.wins[0]?.title ?? app?.id ?? "")
    property string iconName: app?.entry?.icon ?? app?.cls ?? ""
    property bool lit: false
    readonly property var wins: app?.wins ?? []
    readonly property bool running: wins.length > 0
    readonly property bool focused: wins.some(t => t === Hypr.active && !Hypr.isHidden(t))
    property bool launching: false
    signal tapped()
    width: dock.icon + 6; height: dock.icon + 6

    readonly property real centre: dock.vertical ? y + height / 2 : x + width / 2
    readonly property real dist: Math.abs(dock.pointer - centre)
    readonly property real near: !Motion.on ? 1 : ma.containsMouse ? (Config.d.dockMagnify ? Config.d.dockZoom : 1.06) : Config.d.dockMagnify && dist < 120 ? 1 + (Config.d.dockZoom - 1) * Math.pow(Math.max(0, 1 - dist / 120), 1.6) : 1
    property real grow: near
    Behavior on grow { NumberAnimation { duration: Motion.hover * 1.5; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }

    Item {
        id: face
        width: dock.icon; height: dock.icon
        anchors.centerIn: parent
        scale: root.grow * press
        property real press: ma.pressed ? 0.88 : 1
        Behavior on press { NumberAnimation { duration: Motion.press; easing.type: Easing.OutCubic } }
        property real lift: 0
        transformOrigin: dock.vertical ? (dock.leftEdge ? Item.Left : Item.Right) : Item.Bottom
        transform: Translate { x: (ma.drag.active && !dock.vertical ? ghost.x : 0) + (dock.vertical ? (dock.leftEdge ? 1 : -1) * (root.grow - 1) * 18 + (dock.leftEdge ? 1 : -1) * face.lift : 0); y: dock.vertical ? (ma.drag.active ? ghost.y : 0) : -(root.grow - 1) * 18 - face.lift }
        AppIcon { anchors.fill: parent; name: root.iconName; size: dock.icon; visible: root.iconName !== "" && status !== Image.Error; opacity: root.launching ? 0.8 : 1 }
        Icon { anchors.centerIn: parent; visible: root.iconName === ""; name: "web_asset"; size: dock.icon * 0.7 }
        // launch pulse: runs until a window really appears (or 6 s)
        SequentialAnimation on lift {
            running: root.launching && Motion.on; loops: Animation.Infinite
            NumberAnimation { to: 9; duration: 260; easing.type: Easing.OutQuad }
            NumberAnimation { to: 0; duration: 300; easing.type: Easing.InOutQuad }
        }
        onLiftChanged: if (!root.launching && lift !== 0 && !settle.running) settle.start()
        NumberAnimation { id: settle; target: face; property: "lift"; to: 0; duration: 160; easing.type: Easing.OutCubic }
    }
    // running indicator: one dot per window, up to three; wide when focused
    Row {
        visible: Config.d.dockDots !== "none"
        spacing: 3
        anchors.horizontalCenter: dock.vertical ? undefined : parent.horizontalCenter
        anchors.verticalCenter: dock.vertical ? parent.verticalCenter : undefined
        rotation: dock.vertical ? 90 : 0
        x: dock.vertical ? (dock.leftEdge ? -8 - width / 2 : parent.width + 8 - width / 2) : 0
        y: dock.vertical ? 0 : parent.height + 1
        Repeater {
            model: Config.d.dockDots === "line" ? Math.min(1, root.wins.length) : Math.min(3, root.wins.length)
            Rectangle {
                width: Config.d.dockDots === "line" ? (root.focused ? dock.icon * 0.6 : dock.icon * 0.28) : root.focused && index === 0 ? 14 : 4; height: 4; radius: 2
                color: root.focused ? Theme.brand : Theme.text; opacity: root.focused ? 1 : 0.7
                Behavior on width { NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
                NumberAnimation on scale { from: 0; to: 1; duration: Motion.widget; easing.type: Easing.OutCubic }
            }
        }
    }
    Rectangle { visible: root.lit; anchors.fill: face; radius: dock.icon * 0.24; color: "transparent"; border.width: 2; border.color: Theme.accent }
    onRunningChanged: if (running) launching = false
    Timer { running: root.launching; interval: 6000; onTriggered: root.launching = false }
    Connections { target: Apps; function onLaunched(id) { if (root.app && id === root.app.id && !root.running) root.launching = true } }

    // enter animation
    NumberAnimation on opacity { from: 0; to: 1; duration: Motion.widget }

    Tap {
        id: ma
        anchors.fill: parent
        anchors.margins: -3
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        drag.target: !root.special && root.app?.pinned ? ghost : null
        drag.threshold: 12
        onEntered: root.dock.showPreview(root)
        onExited: root.dock.hidePreview()
        onClicked: m => {
            if (root.special) return root.tapped()
            if (m.button === Qt.RightButton) return root.menu()
            if (m.button === Qt.MiddleButton) return Apps.launch(root.app.entry)
            if (!root.running) return Apps.launch(root.app.entry)
            root.dock.hidePreview()
            const ws = root.wins, i = ws.findIndex(t => t === Hypr.active)
            if (ws.length === 1) { if (i === 0 && !Hypr.isHidden(ws[0])) Hypr.minimize(ws[0]); else Hypr.focus(ws[0]) }
            else Hypr.focus(ws[(i + 1) % ws.length])
        }
        onReleased: {
            if (!drag.active) return
            const step = (root.dock.vertical ? root.height : root.width) + Config.d.dockGap
            const move = Math.round((root.dock.vertical ? ghost.y : (Lang.rtl ? -1 : 1) * ghost.x) / step)
            const list = [...Config.d.dockApps], from = list.indexOf(root.app.id)
            ghost.x = 0; ghost.y = 0
            if (!move || from < 0) return
            list.splice(from, 1); list.splice(Math.max(0, Math.min(list.length, from + move)), 0, root.app.id)
            Config.d.dockApps = list
        }
    }
    Item { id: ghost; width: 1; height: 1 }
    z: ma.drag.active ? 5 : 0
    function menu() {
        const p = root.mapToItem(null, 0, 0), e = root.app.entry, items = []
        for (const t of root.wins.slice(0, 6)) items.push({ text: t.title || root.label, icon: Hypr.isHidden(t) ? "visibility_off" : "web_asset", run: () => Hypr.focus(t) })
        if (root.wins.length) items.push({ sep: true })
        if (e) {
            items.push({ text: root.running ? qsTr("New window") : qsTr("Open"), icon: "open_in_new", run: () => Apps.launch(e) })
            for (const a of (e.actions ?? []).slice(0, 4)) items.push({ text: a.name, icon: "chevron_right", run: () => a.execute() })
            items.push({ text: root.app.pinned ? qsTr("Remove from dock") : qsTr("Keep in dock"), icon: "push_pin", run: () => Config.toggleIn("dockApps", root.app.id) })
        }
        if (root.running) {
            items.push({ sep: true })
            const w = root.wins[0]
            if (!Hypr.isHidden(w)) items.push({ text: qsTr("Minimise"), icon: "remove", run: () => Hypr.minimize(w) })
            for (let i = 1; i <= Hypr.wsCount; i++) if (i !== w.workspace?.id && i <= 4) items.push({ text: qsTr("Move to workspace ") + Hypr.wsName(i), icon: "arrow_forward", run: () => Hypr.moveTo(w, i) })
            items.push({ text: root.wins.length > 1 ? qsTr("Close all") : qsTr("Close"), icon: "close", danger: true, run: () => { for (const t of root.wins) Hypr.close(t) } })
        }
        items.push({ sep: true }, { text: qsTr("Dock settings"), icon: "settings", run: () => Actions.app("settings", "dock") })
        const s = root.dock.screen, winX = (s.width - root.dock.width) / 2
        Panels.context = { screen: s.name, up: !root.dock.vertical, x: root.dock.vertical ? (root.dock.leftEdge ? root.dock.thick + 24 : s.width - 270) : winX + p.x - 80, y: root.dock.vertical ? p.y + 40 : s.height - root.dock.thick - 22, items: items }
    }
}
