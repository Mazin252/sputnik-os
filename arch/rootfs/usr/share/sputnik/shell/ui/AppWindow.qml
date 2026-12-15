import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Glass application window: title bar with icon and buttons, optional sidebar, pages loaded on demand.
FloatingWindow {
    id: win
    property string name: ""
    property string iconName: ""
    property var pages: []                 // [{ id, name, icon, page: Component, group }]
    property string page: Quickshell.env("SPUTNIK_PAGE") || (pages[0]?.id ?? "")
    property bool hasSidebar: pages.length > 1
    property string search: ""
    property alias item: body.item
    property Component header: null
    property real w: 1040
    property real h: 690
    title: name
    implicitWidth: Math.min(w, (screen?.width ?? 1920) - 60)
    implicitHeight: Math.min(h, (screen?.height ?? 1080) - 130)
    minimumSize: Qt.size(Math.min(600, implicitWidth), Math.min(380, implicitHeight))
    color: "transparent"
    onClosed: Qt.quit()
    // Hyprland tells every window it is maximised, so the real state is asked from the compositor
    readonly property var self: Hypr.windows.find(t => Hypr.cls(t) === Quickshell.env("QS_APP_ID")) ?? null
    readonly property int state: self?.lastIpcObject?.fullscreen ?? 0
    readonly property var current: pages.find(p => p.id === page) ?? pages[0]
    IpcHandler { target: "app"; function showPage(p: string) { if (p) win.page = p; Hypr.lua(`local w = hl.get_windows({ class = "${Quickshell.env("QS_APP_ID")}" })[1]; if w then Sputnik.focus(w.address) end`) } }
    Component.onCompleted: Panels.editing = false

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.surface, Theme.solid ? 0.98 : Math.max(0.45, Math.min(0.97, (Theme.glassOpacity + 0.30) * Config.d.opWindow)))
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Theme.alpha(Theme.elevated, 0.35) } GradientStop { position: 0.6; color: "transparent" } } }
    }
    Rectangle {
        id: side
        anchors.left: parent.left
        LayoutMirroring.enabled: Lang.rtl
        LayoutMirroring.childrenInherit: true
        visible: win.hasSidebar
        width: win.hasSidebar ? 232 : 0
        height: parent.height
        color: Theme.dark ? Qt.rgba(1, 1, 1, 0.035) : Qt.rgba(0.1, 0.25, 0.5, 0.05)
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line; opacity: 0.6 }
        Row {
            anchors.left: parent.left; anchors.leftMargin: 18; y: 15; spacing: 11
            AppIcon { name: win.iconName; size: 26; anchors.verticalCenter: parent.verticalCenter }
            T { text: win.name; size: 15; weight: 640; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { width: parent.width; height: 50; onPressed: win.startSystemMove(); z: -1 }
        Scroll {
            anchors { fill: parent; topMargin: 58; leftMargin: 12; rightMargin: 12; bottomMargin: 12 }
            Column {
                width: parent.width
                spacing: 2
                Repeater {
                    model: win.pages
                    Column {
                        required property var modelData
                        required property int index
                        width: parent.width
                        Section { visible: !!modelData.group; text: modelData.group ?? ""; leftPadding: 10; topPadding: 6; height: 32 }
                        Rectangle {
                            readonly property bool on: win.page === modelData.id
                            width: parent.width; height: 38; radius: 11
                            color: on ? Theme.alpha(Theme.accent, 0.80) : nt.hot ? Theme.hover : "transparent"
                            Behavior on color { ColorAnimation { duration: Motion.hover } }
                            Icon { anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; size: 19; color: parent.on ? Theme.accentInk : Theme.text }
                            T { anchors.left: parent.left; anchors.leftMargin: 42; width: parent.width - 50; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; size: 14; weight: 520; color: parent.on ? Theme.accentInk : Theme.text }
                            Tap { id: nt; anchors.fill: parent; onClicked: win.page = modelData.id }
                        }
                    }
                }
            }
        }
    }
    // title bar
    Item {
        id: bar
        LayoutMirroring.enabled: Lang.rtl
        LayoutMirroring.childrenInherit: true
        anchors { left: side.right; right: parent.right; top: parent.top }
        height: 52
        MouseArea { anchors.fill: parent; onPressed: win.startSystemMove(); onDoubleClicked: Hypr.lua("Sputnik.maximize()") }
        Row {
            anchors.left: parent.left; anchors.leftMargin: 20; anchors.verticalCenter: parent.verticalCenter; spacing: 11
            AppIcon { visible: !win.hasSidebar; name: win.iconName; size: 26; anchors.verticalCenter: parent.verticalCenter }
            T { text: win.hasSidebar ? (win.current?.name ?? "") : win.name; size: 17; weight: 640; anchors.verticalCenter: parent.verticalCenter }
        }
        Loader { anchors { right: btns.left; rightMargin: 12; verticalCenter: parent.verticalCenter } sourceComponent: win.header }
        // the window buttons: one glass pill, close in Sputnik red
        Rectangle {
            id: btns
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            width: wb.width + 8; height: 34; radius: 17
            color: Theme.fill; border.width: 1; border.color: Theme.alpha(Theme.line, 0.22)
            Row {
                id: wb
                anchors.centerIn: parent
                spacing: 2
                Btn { size: 28; icon: "remove"; iconSize: 16; round: true; onClicked: Hypr.lua("Sputnik.minimize()") }
                Btn { size: 28; icon: win.state === 1 ? "filter_none" : "crop_square"; iconSize: 13; round: true; onClicked: Hypr.lua("Sputnik.maximize()"); onSecondary: Hypr.lua('hl.dispatch(hl.dsp.global("sputnik:snaplayouts"))') }
                Btn { size: 28; icon: win.state === 2 ? "close_fullscreen" : "open_in_full"; iconSize: 14; round: true; onClicked: Hypr.lua("Sputnik.fullscreen()") }
                Rectangle { width: 28; height: 28; radius: 14; color: ct.pressed ? Qt.darker(Theme.brand, 1.25) : ct.hot ? Qt.lighter(Theme.brand, 1.12) : Theme.alpha(Theme.brand, 0.85); scale: ct.pressed ? 0.92 : 1
                    Behavior on color { ColorAnimation { duration: Motion.hover } } Behavior on scale { NumberAnimation { duration: Motion.press } }
                    Icon { anchors.centerIn: parent; name: "close"; size: 16; color: "#ffffff" } Tap { id: ct; anchors.fill: parent; onClicked: Qt.quit() } }
            }
        }
    }
    Loader {
        id: body
        LayoutMirroring.enabled: Lang.rtl
        LayoutMirroring.childrenInherit: true
        anchors { left: side.right; right: parent.right; top: bar.bottom; bottom: parent.bottom }
        sourceComponent: win.current?.page ?? null
        opacity: 1
        transform: Translate { id: slide }
        onLoaded: if (Motion.on) enter.restart()
        ParallelAnimation { id: enter
            NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: Motion.popupIn }
            NumberAnimation { target: slide; property: "y"; from: 10; to: 0; duration: Motion.popupIn; easing.type: Easing.OutCubic } }
    }
}
