import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.ui

// All widgets of one screen live on a single surface.
PanelWindow {
    id: win
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "sputnik-desktop"
    // The keyboard belongs to the windows. A desktop that takes it on every click keeps it: Hyprland still counts the window as
    // focused, so clicking that window again does not bring the keyboard back and nothing can be typed. So the desktop asks
    // for keys only while a text box of a widget is being edited, and gives them back as soon as the pointer moves onto a
    // window.
    WlrLayershell.keyboardFocus: typing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    readonly property bool editing: !!home.Window.activeFocusItem && "cursorPosition" in home.Window.activeFocusItem
    readonly property bool typing: pointer.hovered && (editing || icons.naming !== "")
    onTypingChanged: if (!typing) home.forceActiveFocus()
    Item { id: home; anchors.fill: parent; HoverHandler { id: pointer } }
    readonly property real u: Math.max(0.62, Math.min(2.2, Math.min(width / 1920, height / 1080)))
    readonly property bool edit: Panels.editing

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => { home.forceActiveFocus(); icons.sel = ""; icons.naming = ""; if (m.button === Qt.RightButton) win.menu(m.x, m.y) }
        onPressAndHold: Panels.editing = !Panels.editing
    }
    DropArea { anchors.fill: parent; keys: ["text/uri-list"]; onDropped: d => { if (d.hasUrls) win.dropped([...d.urls], d) } }
    // files dropped on the desktop: the user says what should happen, a file never moves by surprise
    function dropped(urls, d) {
        const files = urls.map(u => String(u)).filter(u => u.startsWith("file://")).map(u => decodeURIComponent(u.slice(7)))
        const shelf = () => { Local.shelfAdd(urls); Panels.show("shelf", win.screen) }
        d.accept(Qt.CopyAction)
        if (!files.length || !Config.d.deskShow || !Config.d.deskFiles) return shelf()
        const go = how => () => Quickshell.execDetached(["/usr/lib/sputnik/desk", how, ...files])
        Panels.context = { screen: screen.name, x: d.x, y: d.y, items: [
            { text: qsTr("Move to the desktop"), icon: "drive_file_move", run: go("move") }, { text: qsTr("Copy to the desktop"), icon: "content_copy", run: go("copy") }, { text: qsTr("Make a shortcut"), icon: "link", run: go("link") },
            { sep: true }, { text: qsTr("Put on the Orbit Shelf"), icon: "inventory_2", run: shelf } ] }
    }

    // layout grid while editing
    Rectangle { anchors.fill: parent; color: "#000814"; opacity: win.edit ? 0.32 : 0; Behavior on opacity { NumberAnimation { duration: Motion.widget } } }

    Item {
        anchors.fill: parent
        visible: Config.d.showWidgets || win.edit
        opacity: Panels.open === "launchpad" || LockState.locking ? 0 : 1
        scale: Panels.open === "launchpad" ? 0.985 : 1
        Behavior on opacity { NumberAnimation { duration: Motion.popupIn } }
        Behavior on scale { NumberAnimation { duration: Motion.popupIn; easing.type: Easing.OutCubic } }
        Repeater {
            model: ScriptModel { values: Widgets.current; objectProp: "id" }
            WidgetHost { required property var modelData; info: modelData; desk: win }
        }
    }

    Loader { id: iconsLoader; anchors.fill: parent; active: Config.d.deskShow; visible: !win.edit && Panels.open !== "launchpad" && !LockState.locking; sourceComponent: DeskIcons { desk: win } }
    readonly property var icons: iconsLoader.item ?? ({ sel: "", naming: "" })

    // edit toolbar
    Glass {
        id: tools
        visible: opacity > 0
        opacity: win.edit ? 1 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.edit ? 52 : 36
        width: tr.implicitWidth + 28; height: 52; radius: 26; strength: 1.6
        Behavior on opacity { NumberAnimation { duration: Motion.popupIn } }
        Behavior on y { NumberAnimation { duration: Motion.popupIn; easing.type: Easing.OutCubic } }
        Row {
            id: tr
            anchors.centerIn: parent
            spacing: 6
            T { text: qsTr("Edit desktop"); weight: 620; size: 14; anchors.verticalCenter: parent.verticalCenter; rightPadding: 10 }
            Repeater {
                model: Widgets.layouts
                Btn { required property var modelData; text: modelData.name; kind: "fill"; size: 34; onClicked: Widgets.commit(Widgets.arrange(modelData.list)) }
            }
            Btn { icon: "restart_alt"; text: qsTr("Reset"); kind: "fill"; size: 34; onClicked: Widgets.reset() }
            Btn { icon: "workspaces"; checked: Config.d.widgetsPerWs; text: qsTr("Per workspace"); kind: "fill"; size: 34; onClicked: Config.d.widgetsPerWs = !Config.d.widgetsPerWs }
            Btn { icon: Config.d.widgetsLocked ? "lock" : "lock_open"; checked: Config.d.widgetsLocked; text: qsTr("Lock"); kind: "fill"; size: 34; onClicked: Config.d.widgetsLocked = !Config.d.widgetsLocked }
            Btn { icon: "grid_view"; checked: Config.d.snapWidgets; text: qsTr("Snap"); kind: "fill"; size: 34; onClicked: Config.d.snapWidgets = !Config.d.snapWidgets }
            Btn { icon: "check"; text: qsTr("Done"); kind: "accent"; size: 34; onClicked: Panels.editing = false }
        }
    }
    Gallery { desk: win }

    function menu(x, y) {
        Panels.close()
        Panels.context = { screen: screen.name, x: x, y: y, items: [
            { text: qsTr("Change wallpaper"), icon: "wallpaper", run: () => Panels.show("wallpapers", win.screen) },
            { text: qsTr("Edit desktop and widgets"), icon: "widgets", run: () => Panels.editing = true },
            { text: Config.d.showWidgets ? qsTr("Hide widgets") : qsTr("Show widgets"), icon: Config.d.showWidgets ? "visibility_off" : "visibility", run: () => Config.d.showWidgets = !Config.d.showWidgets },
            { text: Config.d.deskShow ? qsTr("Hide desktop icons") : qsTr("Show desktop icons"), icon: "apps", run: () => Config.d.deskShow = !Config.d.deskShow },
            { sep: true },
            { text: qsTr("Open terminal"), icon: "terminal", run: () => Apps.run(["xfce4-terminal"]) },
            { text: qsTr("Get apps"), icon: "shopping_bag", run: () => Actions.app("software", "store") },
            { text: qsTr("Open files"), icon: "folder", run: () => Apps.run(["thunar"]) },
            { text: qsTr("Orbit Shelf"), icon: "inventory_2", run: () => Panels.show("shelf", win.screen) },
            { sep: true },
            { text: qsTr("Display settings"), icon: "monitor", run: () => Actions.app("settings", "display") },
            { text: qsTr("Customise"), icon: "palette", run: () => Actions.app("settings", "customise") } ] }
    }
}
