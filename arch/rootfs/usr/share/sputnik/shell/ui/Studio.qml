import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Appearance Studio: everything about the look on one page, with a live picture of the desktop. Changes apply at once everywhere.
PageScroll {
    id: st
    signal openPage(string p)
    Component.onCompleted: Walls.load()
    readonly property bool wide: width > 900
    readonly property real lw: wide ? (width - 14) * 0.54 - 6 : width - 14
    readonly property real rw: wide ? (width - 14) * 0.46 - 6 : width - 14

    // a row of tiles with arrows
    component Strip: Item {
        id: sp
        property alias model: lv.model
        property alias delegate: lv.delegate
        property real tile: 110
        property int at: -1
        width: parent.width
        ListView { id: lv; anchors { fill: parent; leftMargin: 30; rightMargin: 30 } orientation: ListView.Horizontal; spacing: 10; clip: true; boundsBehavior: Flickable.StopAtBounds; layoutDirection: Lang.rtl ? Qt.RightToLeft : Qt.LeftToRight
            Behavior on contentX { enabled: Motion.on && !lv.moving; NumberAnimation { duration: Motion.page; easing.type: Easing.OutCubic } }
            onCountChanged: show.restart()
            Timer { id: show; interval: 60; running: true; onTriggered: if (sp.at > 0) lv.positionViewAtIndex(sp.at, ListView.Center) } }
        function step(d) { lv.contentX = Math.max(lv.originX, Math.min(lv.originX + Math.max(0, lv.contentWidth - lv.width), lv.contentX + d * (tile + 10) * 2)) }
        Btn { anchors { left: parent.left; verticalCenter: parent.verticalCenter } size: 26; round: true; icon: "chevron_left"; onClicked: sp.step(Lang.rtl ? 1 : -1) }
        Btn { anchors { right: parent.right; verticalCenter: parent.verticalCenter } size: 26; round: true; icon: "chevron_right"; onClicked: sp.step(Lang.rtl ? -1 : 1) }
    }
    component Line: Row {
        id: ln
        property string icon; property string label; property real value; property real from: 0; property real to: 1; property string shown
        signal moved(real v)
        width: parent.width; height: 36; spacing: 12
        Icon { name: ln.icon; size: 20; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
        T { width: 118; text: ln.label; size: 13; weight: 500; anchors.verticalCenter: parent.verticalCenter }
        Slide { width: parent.width - 20 - 118 - 50 - 36; anchors.verticalCenter: parent.verticalCenter; from: ln.from; to: ln.to; value: ln.value; onMoved: v => ln.moved(v) }
        T { width: 50; text: ln.shown; size: 12.5; dim: true; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
    }
    // ready-made kinds of glass: they only set the sliders below
    readonly property var kinds: [
        { name: qsTr("Sputnik"), glass: 1.0, blur: 8, tint: 0, rounding: 18, border: 1, shadow: 1 }, { name: qsTr("Clear"), glass: 0.55, blur: 4, tint: 0, rounding: 18, border: 1, shadow: 0.8 },
        { name: qsTr("Frosted"), glass: 0.85, blur: 14, tint: 0, rounding: 22, border: 1, shadow: 1 }, { name: qsTr("Tinted"), glass: 0.95, blur: 9, tint: 0.6, rounding: 20, border: 1, shadow: 1 },
        { name: qsTr("Deep"), glass: 1.35, blur: 10, tint: 0.15, rounding: 16, border: 1, shadow: 1.5 }, { name: qsTr("Flat"), glass: 1.7, blur: 1, tint: 0, rounding: 10, border: 0, shadow: 0.4 } ]
    function near(a, b) { return Math.abs(a - b) < 0.04 }
    function isKind(k) { const d = Config.d; return near(d.glass, k.glass) && near(d.blur, k.blur) && near(d.tint, k.tint) && d.rounding === k.rounding }
    function useKind(k) { const d = Config.d; d.glass = k.glass; d.blur = k.blur; d.tint = k.tint; d.rounding = k.rounding; d.borderSize = k.border; d.shadowStrength = k.shadow; d.shadows = k.shadow > 0.05 }
    function reset() { const d = Config.d; useKind(kinds[0]); d.accent = ""; d.mode = "theme"; d.opWindow = 1; d.opPopup = 1; d.opDock = 1; d.opBar = 1; d.widgetOpacity = 1; d.font = "Inter"; d.fontScale = 1; d.fontWeight = 0; d.fontMono = "JetBrains Mono"; d.motion = 1; d.bounce = 1; d.adaptive = true; d.colorIntensity = 0.55; d.lockedColors = ({}); d.iconTheme = "Sputnik"; Theme.apply("lunar-blue") }

    Flow {
        width: parent.width; spacing: 12
        layoutDirection: Lang.rtl ? Qt.RightToLeft : Qt.LeftToRight
        // ---------------------------------------------------------------------------------------------- left: look and glass
        Column {
            width: st.lw; spacing: 12
            Group { title: qsTr("Theme"); note: Theme.chosen.name
                Strip { height: 128; tile: 104; model: Theme.themes; at: Theme.themes.findIndex(t => t.id === Config.d.theme)
                    delegate: Item { required property var modelData; readonly property bool on: Config.d.theme === modelData.id; width: 104; height: 126
                        Rectangle { width: 104; height: 98; radius: 14; color: modelData.background; border.width: on ? 2.5 : 1; border.color: on ? Theme.accent : Theme.line; scale: tt.pressed ? 0.96 : tt.hot ? 1.02 : 1
                            Behavior on scale { NumberAnimation { duration: Motion.press; easing.type: Easing.OutCubic } }
                            Round { anchors { fill: parent; margins: 2.5 } radius: 12; source: "file://" + modelData.wallpaper; px: 260 }
                            Rectangle { x: 10; y: 12; width: 50; height: 36; radius: 7; color: Theme.alpha(Qt.color(modelData.surface), Math.min(1, modelData.glassOpacity + 0.2)); border.width: 1; border.color: Theme.alpha(Qt.color(modelData.border), 0.5)
                                Rectangle { x: 7; y: 8; width: 28; height: 4; radius: 2; color: modelData.text } Rectangle { x: 7; y: 17; width: 20; height: 4; radius: 2; color: modelData.textSecondary } Rectangle { x: 7; y: 26; width: 12; height: 4; radius: 2; color: modelData.accent } }
                            Rectangle { visible: on; width: 24; height: 24; radius: 12; color: Theme.accent; anchors { right: parent.right; bottom: parent.bottom; margins: 7 } Icon { anchors.centerIn: parent; name: "check"; size: 16; color: Theme.accentInk } } }
                        T { width: 104; horizontalAlignment: Text.AlignHCenter; y: 104; text: modelData.name; size: 12; weight: on ? 640 : 480 }
                        Tap { id: tt; anchors.fill: parent; onClicked: Theme.apply(modelData.id) } } } }
            Group { title: qsTr("Kind of glass")
                Row { id: kr; width: parent.width; height: 100; spacing: 8
                    Repeater { model: st.kinds
                        Item { id: kd; required property var modelData; readonly property bool on: st.isKind(modelData); width: (kr.width - 40) / 6; height: 98
                            Rectangle { width: parent.width; height: 72; radius: 12; clip: true; color: Theme.background; border.width: kd.on ? 2.5 : 1; border.color: kd.on ? Theme.accent : Theme.line
                                Round { anchors { fill: parent; margins: 2 } radius: 10; source: "file://" + Config.d.wallpaper; px: 220; opacity: 0.8 }
                                Rectangle { anchors.centerIn: parent; width: parent.width * 0.66; height: 42; radius: kd.modelData.rounding * 0.4; border.width: kd.modelData.border; border.color: Theme.lineStrong
                                    color: { const s = Theme.surface, a = Theme.accent, k = kd.modelData.tint * 0.5; return Qt.rgba(s.r + (a.r - s.r) * k, s.g + (a.g - s.g) * k, s.b + (a.b - s.b) * k, Math.min(0.96, 0.62 * kd.modelData.glass)) }
                                    Row { x: 6; y: 6; spacing: 3; Repeater { model: ["#ff5a6e", "#f5b942", "#34c88a"]; Rectangle { required property string modelData; width: 4; height: 4; radius: 2; color: modelData } } } } }
                            T { width: parent.width; horizontalAlignment: Text.AlignHCenter; y: 77; text: kd.modelData.name; size: 12; weight: kd.on ? 640 : 480 }
                            Tap { anchors.fill: parent; onClicked: st.useKind(kd.modelData) } } } } }
            Group { title: qsTr("Glass"); note: Perf.plain ? qsTr("Blur is off in the profile %1").arg(Perf.names[Perf.profile]) : ""
                Line { icon: "opacity"; label: qsTr("Transparency"); from: 0.3; to: 1.7; value: 2 - Config.d.glass; shown: Math.round((2 - Config.d.glass) * 50) + "%"; onMoved: v => Config.d.glass = Math.round((2 - v) * 50) / 50 }
                Line { icon: "blur_on"; label: qsTr("Blur"); from: 1; to: 16; value: Config.d.blur; shown: Math.round(Config.d.blur / 16 * 100) + "%"; opacity: Perf.plain ? 0.45 : 1; onMoved: v => Config.d.blur = Math.round(v) }
                Line { icon: "format_color_fill"; label: qsTr("Tint"); value: Config.d.tint; shown: Math.round(Config.d.tint * 100) + "%"; onMoved: v => Config.d.tint = Math.round(v * 50) / 50 }
                Line { icon: "rounded_corner"; label: qsTr("Corners"); from: 0; to: 28; value: Config.d.rounding; shown: Config.d.rounding + " px"; onMoved: v => Config.d.rounding = Math.round(v) }
                Line { icon: "border_style"; label: qsTr("Border"); from: 0; to: 4; value: Config.d.borderSize; shown: Config.d.borderSize + " px"; onMoved: v => Config.d.borderSize = Math.round(v) }
                Line { icon: "ev_shadow"; label: qsTr("Shadow"); from: 0; to: 1.6; value: Config.d.shadows ? Config.d.shadowStrength : 0; shown: Math.round((Config.d.shadows ? Config.d.shadowStrength : 0) / 1.6 * 100) + "%"; onMoved: v => { Config.d.shadowStrength = Math.round(v * 20) / 20; Config.d.shadows = v > 0.05 } } }
            Group { title: qsTr("Density of each surface"); note: qsTr("Text always stays readable")
                Repeater { model: [["opWindow", "web_asset", qsTr("Windows")], ["opPopup", "select_window", qsTr("Panels and menus")], ["opDock", "dock_to_bottom", qsTr("Dock")], ["opBar", "toolbar", qsTr("Top bar")], ["widgetOpacity", "widgets", qsTr("Widgets")]]
                    Line { required property var modelData; icon: modelData[1]; label: modelData[2]; from: 0.3; to: 1.8; value: Config.d[modelData[0]]; shown: Math.round(Config.d[modelData[0]] * 100) + "%"; onMoved: v => Config.d[modelData[0]] = Math.round(v * 20) / 20 } } }
        }
        // ---------------------------------------------------------------------------------------------- right: preview, colour, type
        Column {
            width: st.rw; spacing: 12
            Card { id: pv; width: parent.width; height: (width - 24) * 0.5625 + 24
                readonly property real u: (width - 24) / 1920
                Round { id: scene; x: 12; y: 12; width: parent.width - 24; height: parent.height - 24; radius: 12; source: "file://" + Config.d.wallpaper; px: 900 }
                Rectangle { anchors.fill: scene; radius: 12; color: "transparent"; border.width: 1; border.color: Theme.line }
                Item { anchors.fill: scene; clip: true; LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true
                    // the real pieces, smaller: they follow the same settings
                    Rectangle { width: parent.width; height: Config.d.barHeight * pv.u; color: Theme.alpha(Theme.background, Theme.solid ? 0.94 : Math.max(0.12, Math.min(1, 0.52 * Config.d.opBar)))
                        Star { dim: 7; x: 5; anchors.verticalCenter: parent.verticalCenter } T { anchors.centerIn: parent; text: Time.hm; size: 6.5; weight: 640 } }
                    Glass { x: 40 * pv.u; y: 92 * pv.u; width: 210 * pv.u; height: 210 * pv.u; radius: 20 * pv.u; strength: Config.d.widgetOpacity
                        Rectangle { anchors.centerIn: parent; width: parent.width * 0.74; height: width; radius: width / 2; color: "transparent"; border.width: 1; border.color: Theme.text2
                            Rectangle { x: parent.width / 2 - 0.5; y: parent.height * 0.18; width: 1.5; height: parent.height * 0.32; color: Theme.text } Rectangle { x: parent.width / 2; y: parent.height / 2 - 0.5; width: parent.width * 0.26; height: 1.5; color: Theme.brand } } }
                    Glass { x: 268 * pv.u; y: 92 * pv.u; width: 212 * pv.u; height: 210 * pv.u; radius: 20 * pv.u; strength: Config.d.widgetOpacity; T { anchors.centerIn: parent; text: Time.now.getDate(); size: 16; weight: 700 } }
                    Glass { x: 40 * pv.u; y: 320 * pv.u; width: 440 * pv.u; height: 142 * pv.u; radius: 20 * pv.u; strength: Config.d.widgetOpacity; Meter { x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20; height: 4; value: 0.6 } }
                    Rectangle { x: 620 * pv.u; y: 210 * pv.u; width: 900 * pv.u; height: 560 * pv.u; radius: Config.d.rounding * pv.u * 1.6; clip: true
                        color: Theme.alpha(Theme.surface, Theme.solid ? 0.98 : Math.max(0.45, Math.min(0.97, (Theme.glassOpacity + 0.30) * Config.d.opWindow))); border.width: Config.d.borderSize ? 1 : 0; border.color: Theme.lineStrong
                        Rectangle { width: parent.width * 0.27; height: parent.height; color: Theme.alpha(Theme.text, 0.05); radius: parent.radius
                            Column { x: 8; y: 16; spacing: 5; Repeater { model: 5; Rectangle { required property int index; width: pv.width * 0.095; height: 9; radius: 4; color: index === 1 ? Theme.accent : Theme.alpha(Theme.text, 0.13) } } } }
                        Row { anchors { right: parent.right; rightMargin: 8 } y: 7; spacing: 4; Repeater { model: 3; Rectangle { required property int index; width: 7; height: 7; radius: 4; color: index === 2 ? Theme.brand : Theme.alpha(Theme.text, 0.35) } } }
                        Column { x: parent.width * 0.32; y: 24; spacing: 7
                            T { text: qsTr("Sputnik OS"); size: 11; weight: 650 } T { text: qsTr("This is how text looks"); size: 8; dim: true }
                            Rectangle { width: 54; height: 14; radius: 5; color: Theme.accent; T { anchors.centerIn: parent; text: "OK"; size: 7.5; weight: 650; color: Theme.accentInk } } } }
                    Glass { readonly property bool side: Config.d.dockEdge !== "bottom"; readonly property real th: (Config.d.dockIcon + 24) * pv.u; readonly property real ln: 8 * (Config.d.dockIcon + 6 + Config.d.dockGap) * pv.u + 12
                        width: side ? th : ln; height: side ? ln : th; radius: 24 * pv.u; strength: 1.1; own: Config.d.opDock; bare: !Config.d.dockGlass; strongLine: true
                        x: Config.d.dockEdge === "left" ? 5 : Config.d.dockEdge === "right" ? parent.width - width - 5 : (parent.width - width) / 2; y: side ? (parent.height - height) / 2 : parent.height - height - 5
                        Grid { anchors.centerIn: parent; columns: parent.side ? 1 : 8; spacing: (6 + Config.d.dockGap) * pv.u
                            Repeater { model: ["sputnik-launchpad", "thunar", "firefox", "sputnik-terminal", "sputnik-mission", "sputnik-images", "sputnik-store", "sputnik-settings"]; AppIcon { required property string modelData; size: Config.d.dockIcon * pv.u; name: modelData } } } }
                } }
            Group { title: qsTr("Wallpaper")
                Strip { height: 70; tile: 108; model: Walls.list; at: Walls.list.indexOf(Config.d.wallpaper)
                    delegate: Round { required property string modelData; readonly property bool on: Config.d.wallpaper === modelData; width: 108; height: 68; radius: 11; source: "file://" + modelData; px: 220
                        Rectangle { anchors.fill: parent; radius: 11; color: "transparent"; border.width: on ? 2.5 : wt.hot ? 1.5 : 0; border.color: Theme.accent }
                        Tap { id: wt; anchors.fill: parent; onClicked: { if (Config.d.wallMode === "daynight") Config.d.wallMode = "fixed"; Config.d.wallpaper = modelData } } } } }
            Group { title: qsTr("Color")
                Row { width: parent.width; height: 42; spacing: (width - 10 * 32) / 9
                    Repeater { model: ["", "#ff3b54", "#e049a8", "#ff7a3c", "#f2b134", "#5fc23f", "#1fb6a6", "#2f8cff", "#7b5cff", "#a66bff"]
                        Rectangle { required property string modelData; readonly property bool on: Config.d.accent === modelData; width: 32; height: 32; radius: 16; color: modelData || Theme.base.accent; border.width: on ? 3 : 0; border.color: Theme.text; scale: ac.pressed ? 0.9 : ac.hot ? 1.1 : 1
                            Behavior on scale { NumberAnimation { duration: Motion.hover; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }
                            Icon { anchors.centerIn: parent; visible: on || modelData === ""; name: on ? "check" : "restart_alt"; size: 17; color: "#fff" } Tap { id: ac; anchors.fill: parent; onClicked: Config.d.accent = modelData } } } }
                Item { width: parent.width; height: 30       // any hue
                    Rectangle { id: hue; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 14; radius: 7
                        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#ff3b3b" } GradientStop { position: 0.17; color: "#ffe23b" } GradientStop { position: 0.33; color: "#3bff5f" } GradientStop { position: 0.5; color: "#3bf3ff" } GradientStop { position: 0.67; color: "#3b57ff" } GradientStop { position: 0.83; color: "#ff3bf0" } GradientStop { position: 1; color: "#ff3b3b" } } }
                    Rectangle { width: 22; height: 22; radius: 11; y: 4; x: Math.max(0, Theme.accent.hsvHue) * (parent.width - 22); color: Theme.accent; border.width: 3; border.color: "#fff" }
                    MouseArea { anchors.fill: parent; preventStealing: true; cursorShape: Qt.PointingHandCursor; function set(x) { Config.d.accent = Qt.hsva(Math.max(0, Math.min(0.999, x / width)), 0.72, 0.98, 1).toString() } onPressed: m => set(m.x); onPositionChanged: m => { if (pressed) set(m.x) } } }
                Rowi { label: qsTr("Light or dark"); Choice { options: [["theme", qsTr("Theme")], ["light", qsTr("Light")], ["dark", qsTr("Dark")], ["auto", qsTr("By time")]]; value: Config.d.mode; onPicked: v => Config.d.mode = v } }
                Rowi { label: qsTr("Adapt colors to the wallpaper"); Toggle { on: Config.d.adaptive; onToggled: v => Config.d.adaptive = v } } }
            Group { title: qsTr("Text")
                Rowi { label: qsTr("Font"); Choice { options: ["Inter", "Noto Sans"].concat(Qt.fontFamilies().filter(f => /^(Roboto|Ubuntu|Cantarell|Open Sans|Fira Sans)$/.test(f))).slice(0, 4).map(f => [f, f]); value: Config.d.font; onPicked: v => Config.d.font = v } }
                Line { icon: "format_size"; label: qsTr("Size"); from: 0.8; to: 1.4; value: Config.d.fontScale; shown: Math.round(Config.d.fontScale * 100) + "%"; onMoved: v => Config.d.fontScale = Math.round(v * 20) / 20 }
                Line { icon: "format_bold"; label: qsTr("Weight"); from: -100; to: 150; value: Config.d.fontWeight; shown: (Config.d.fontWeight > 0 ? "+" : "") + Config.d.fontWeight; onMoved: v => Config.d.fontWeight = Math.round(v / 10) * 10 } }
            Group { title: qsTr("This look")
                Rowi { label: qsTr("Save, share or load"); note: qsTr("As a file"); Btn { text: qsTr("Open"); kind: "fill"; icon: "save"; onClicked: st.openPage("profiles") } }
                Rowi { label: qsTr("Back to the Sputnik look"); note: qsTr("Only colors, glass, text and icons"); Btn { property bool sure: false; text: sure ? qsTr("Press again") : qsTr("Restore"); kind: sure ? "accent" : "fill"; icon: "restart_alt"; onClicked: { if (sure) st.reset(); sure = !sure } } } }
        }
    }
}
