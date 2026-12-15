//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.common
import qs.ui

ShellRoot {
    AppWindow {
        id: win
        name: qsTr("Control Center")
        iconName: "sputnik-settings"
        w: 1240; h: 780
        page: ({ dock: "dock", themes: "themes" })[Quickshell.env("SPUTNIK_PAGE")] || Quickshell.env("SPUTNIK_PAGE") || "optimization"
        pages: [
            { id: "optimization", name: qsTr("Optimization"), icon: "rocket_launch", page: optimization },
            { id: "language", name: qsTr("Language and fonts"), icon: "language", page: language },
            { id: "boot", name: qsTr("Boot experience"), icon: "power_settings_new", page: boot },
            { id: "themes", name: qsTr("Appearance"), icon: "palette", page: themes, group: qsTr("Look") },
            { id: "wallpapers", name: qsTr("Wallpaper"), icon: "wallpaper", page: walls },
            { id: "colors", name: qsTr("Colors"), icon: "contrast", page: colors },
            { id: "glass", name: qsTr("Glass and blur"), icon: "blur_on", page: glass },
            { id: "windows", name: qsTr("Windows"), icon: "web_asset", page: windows },
            { id: "icons", name: qsTr("Icons and cursor"), icon: "mouse", page: icons },
            { id: "dock", name: qsTr("Dock"), icon: "dock_to_bottom", page: dock, group: qsTr("Desktop") },
            { id: "bar", name: qsTr("Top bar"), icon: "toolbar", page: bar },
            { id: "widgets", name: qsTr("Widgets"), icon: "widgets", page: widgets },
            { id: "scenes", name: qsTr("Mission Scenes"), icon: "target", page: scenes },
            { id: "lock", name: qsTr("Lock screen"), icon: "lock", page: lock },
            { id: "notify", name: qsTr("Notifications"), icon: "notifications", page: notifyPage },
            { id: "search", name: qsTr("Search"), icon: "search", page: searchPage },
            { id: "motion", name: qsTr("Animations"), icon: "animation", page: motion, group: qsTr("System") },
            { id: "display", name: qsTr("Display and keyboard"), icon: "monitor", page: display },
            { id: "keys", name: qsTr("Keyboard shortcuts"), icon: "keyboard", page: keysPage },
            { id: "clipboard", name: qsTr("Clipboard"), icon: "content_paste", page: clipPage },
            { id: "access", name: qsTr("Accessibility"), icon: "accessibility_new", page: access },
            { id: "profiles", name: qsTr("Profiles"), icon: "save", page: profiles } ]

        Component { id: themes; Studio { onOpenPage: p => win.page = p } }

        Component { id: walls; PageScroll {
            id: wp
            property string group: "all"
            readonly property var list: Walls.of(group)
            Component.onCompleted: Walls.load()
            Process { id: pick; command: ["/usr/lib/sputnik/pick-file", "image"]; stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) Config.d.wallpaper = p } } }
            Group { title: qsTr("Current")
                Round { width: parent.width; height: width * 0.36; radius: 16; source: "file://" + Config.d.wallpaper; px: 900 }
                Rowi { label: Config.d.wallpaper.split("/").pop(); Btn { text: qsTr("Choose a picture…"); kind: "fill"; icon: "add"; onClicked: pick.running = true } }
                Rowi { label: qsTr("Show the Sputnik mark"); Toggle { on: Config.d.branding; onToggled: v => Config.d.branding = v } } }
            Group { title: qsTr("Change by itself")
                Rowi { label: qsTr("Wallpaper"); Choice { options: [["fixed", qsTr("Stays")], ["rotate", qsTr("Changes")], ["daynight", qsTr("Day and night")]]; value: Config.d.wallMode; onPicked: v => { if (v === "daynight" && !Config.d.wallDay) Config.d.wallDay = Config.d.wallpaper; Config.d.wallMode = v } } }
                Rowi { visible: Config.d.wallMode === "rotate"; label: qsTr("Every"); Choice { options: [[15, qsTr("15 minutes")], [60, qsTr("Hour")], [360, qsTr("6 hours")], [1440, qsTr("Day")]]; value: Config.d.wallMinutes; onPicked: v => Config.d.wallMinutes = v } }
                Rowi { visible: Config.d.wallMode === "daynight"; label: qsTr("By day, from 7:00"); note: Config.d.wallDay.split("/").pop(); Btn { text: qsTr("Use the current one"); kind: "fill"; onClicked: Config.d.wallDay = Config.d.wallpaper } }
                Rowi { visible: Config.d.wallMode === "daynight"; label: qsTr("By night, from 18:00"); note: Config.d.wallNight.split("/").pop(); Btn { text: qsTr("Use the current one"); kind: "fill"; onClicked: Config.d.wallNight = Config.d.wallpaper } }
                Rowi { label: qsTr("Lock screen"); note: Config.d.lockWallpaper ? Config.d.lockWallpaper.split("/").pop() : qsTr("Same as the desktop"); Btn { text: qsTr("Use the current one"); kind: "fill"; onClicked: Config.d.lockWallpaper = Config.d.wallpaper } Btn { visible: Config.d.lockWallpaper !== ""; icon: "restart_alt"; size: 34; onClicked: Config.d.lockWallpaper = "" } } }
            Group { title: qsTr("Collection")
                Choice { bottomPadding: 10; options: Walls.groups.filter(g => Walls.of(g[0]).length > 0); value: wp.group; onPicked: v => wp.group = v }
                Flow { width: parent.width; spacing: 12; bottomPadding: 8
                    Repeater { model: wp.list
                        Round { required property string modelData; width: (parent.width - 24) / 3; height: width * 0.6; radius: 14; source: "file://" + modelData; px: 340
                            Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border.width: Config.d.wallpaper === modelData ? 3 : wt.hot ? 2 : 0; border.color: Theme.accent } Tap { id: wt; anchors.fill: parent; onClicked: Config.d.wallpaper = modelData } } } } }
        } }

        Component { id: colors; PageScroll {
            Group { title: qsTr("Chromatic Engine"); note: qsTr("Colour maths on the wallpaper, run once per picture")
                Rowi { label: qsTr("Adapt colors to the wallpaper"); Toggle { on: Config.d.adaptive; onToggled: v => Config.d.adaptive = v } }
                Rowi { label: qsTr("Intensity"); Num { from: 0; to: 1; value: Config.d.colorIntensity; factor: 100; unit: "%"; onMoved: v => Config.d.colorIntensity = v } }
                Rowi { label: qsTr("Use the wallpaper's accent"); note: qsTr("Picks the strongest colour in the picture"); Btn { text: qsTr("Apply"); kind: "fill"; enabled: !!Theme.chroma; onClicked: Config.d.accent = Theme.chroma.accent } } }
            Group { title: qsTr("Lock colors"); note: qsTr("A locked color stays the same when the wallpaper changes")
                Repeater { model: [["background", qsTr("Background")], ["surface", qsTr("Glass")], ["elevated", qsTr("Raised glass")], ["accent", qsTr("Accent")]]
                    Rowi { required property var modelData; label: modelData[1]
                        Rectangle { width: 30; height: 30; radius: 9; color: Theme[modelData[0]]; border.width: 1; border.color: Theme.line; anchors.verticalCenter: parent.verticalCenter }
                        Btn { readonly property bool on: !!Config.d.lockedColors[modelData[0]]; icon: on ? "lock" : "lock_open"; text: on ? qsTr("Locked") : qsTr("Lock"); kind: "fill"; checked: on; size: 32
                            onClicked: { const l = Object.assign({}, Config.d.lockedColors); if (on) delete l[modelData[0]]; else l[modelData[0]] = Theme[modelData[0]].toString(); Config.d.lockedColors = l } } } } }
            Group { title: qsTr("Custom accent")
                Rowi { label: qsTr("Hex value"); note: qsTr("For example #3da9fc"); Field { width: 150; text: Config.d.accent; hint: "#rrggbb"; onAccepted: t => { if (/^#[0-9a-f]{6}$/i.test(t)) Config.d.accent = t } } Btn { text: qsTr("Theme default"); kind: "fill"; onClicked: Config.d.accent = "" } } }
            Group { title: qsTr("Readability")
                T { width: parent.width; height: 34; text: qsTr("Text on glass: contrast ") + Theme.contrast(Theme.text, Theme.surface).toFixed(1) + " : 1" + (Theme.contrast(Theme.text, Theme.surface) >= 4.5 ? "  ·  passes WCAG AA" : "  ·  below WCAG AA"); size: 13; dim: true } }
        } }

        Component { id: glass; PageScroll {
            Group { title: qsTr("Glass")
                Rowi { label: qsTr("Transparency"); Num { from: 0.3; to: 1.7; value: 2 - Config.d.glass; factor: 50; unit: "%"; onMoved: v => Config.d.glass = 2 - v } }
                Rowi { label: qsTr("Blur strength"); note: qsTr("Drawn by the compositor"); Num { from: 1; to: 16; value: Config.d.blur; onMoved: v => Config.d.blur = v } }
                Rowi { label: qsTr("Widget opacity"); Num { from: 0.3; to: 1.6; value: Config.d.widgetOpacity; factor: 100; unit: "%"; onMoved: v => Config.d.widgetOpacity = v } } }
            Group { title: qsTr("Profile"); note: Perf.renderer ? qsTr("Graphics: ") + Perf.renderer.split(";")[0] : ""
                Repeater { model: [["auto", qsTr("Automatic"), qsTr("Picks a profile for this computer (now: %1)").arg(Perf.names[Perf.profile])], ["full", qsTr("Full Glass"), qsTr("All blur, shadows and animations")], ["balanced", qsTr("Balanced"), qsTr("Cached blur, lighter shadows, the same motion")], ["ultra", qsTr("Ultra Lite"), qsTr("No blur or shadows, short animations. For weak computers")], ["safe", qsTr("Safe Graphics"), qsTr("No effects at all. For graphics problems")]]
                    Rowi { required property var modelData; label: modelData[1]; note: modelData[2]; Btn { icon: Config.d.profile === modelData[0] ? "radio_button_checked" : "radio_button_unchecked"; size: 34; tint: Config.d.profile === modelData[0] ? Theme.accent : Theme.text2; onClicked: Config.d.profile = modelData[0] } } } }
        } }

        Component { id: windows; PageScroll {
            Group { title: qsTr("Style")
                Rowi { label: qsTr("Corner rounding"); Num { from: 0; to: 28; value: Config.d.rounding; unit: qsTr(" px"); onMoved: v => Config.d.rounding = Math.round(v) } }
                Rowi { label: qsTr("Border"); Num { from: 0; to: 4; value: Config.d.borderSize; unit: qsTr(" px"); onMoved: v => Config.d.borderSize = Math.round(v) } }
                Rowi { label: qsTr("Shadows"); Toggle { on: Config.d.shadows; onToggled: v => Config.d.shadows = v } } }
            Group { title: qsTr("Layout")
                Rowi { label: qsTr("Tile windows"); note: qsTr("Windows fill the screen side by side instead of floating"); Toggle { on: Config.d.tiling; onToggled: v => { Config.d.tiling = v; Hypr.setTiling(v) } } } }
            Group { title: qsTr("Behaviour")
                Rowi { label: qsTr("Snap windows at the screen edges"); note: qsTr("Drag a window to a side, a corner or the top"); Toggle { on: Config.d.edgeSnap; onToggled: v => Config.d.edgeSnap = v } }
                Rowi { label: qsTr("Remember size and position"); note: qsTr("Programs open the way they were closed"); Toggle { on: Config.d.rememberWindows; onToggled: v => Config.d.rememberWindows = v } }
                Rowi { label: qsTr("Keyboard shortcuts"); note: qsTr("All optional"); Btn { text: qsTr("Open"); kind: "fill"; onClicked: win.page = "keys" } } }
        } }

        Component { id: notifyPage; PageScroll {
            Group { title: qsTr("Banners")
                Rowi { label: qsTr("Do Not Disturb"); note: qsTr("Urgent ones still appear"); Toggle { on: Config.d.dnd; onToggled: v => Config.d.dnd = v } }
                Rowi { label: qsTr("Quiet while a program fills the screen"); Toggle { on: Config.d.quietFullscreen; onToggled: v => Config.d.quietFullscreen = v } }
                Rowi { label: qsTr("Position"); Choice { options: [["top-left", qsTr("Top left")], ["top-right", qsTr("Top right")], ["bottom-right", qsTr("Bottom right")]]; value: Config.d.notifyCorner; onPicked: v => Config.d.notifyCorner = v } }
                Rowi { label: qsTr("On the lock screen"); note: qsTr("Only which programs, never the text"); Toggle { on: Config.d.lockNotifications; onToggled: v => Config.d.lockNotifications = v } } }
            Group { title: qsTr("Sound")
                Rowi { label: qsTr("Sound"); Choice { options: [["orbit", qsTr("Orbit")], ["glass", qsTr("Glass")], ["beep", "1957"], ["", qsTr("None")]]; value: Config.d.notifySound; onPicked: v => { Config.d.notifySound = v; if (v) Notifs.ring(v) } } }
                Rowi { label: qsTr("Volume"); visible: Config.d.notifySound !== ""; Num { from: 0.1; to: 1; value: Config.d.notifyVolume; factor: 100; unit: "%"; onMoved: v => Config.d.notifyVolume = Math.round(v * 20) / 20 } } }
            Group { title: qsTr("Programs"); note: Config.d.notifyApps.length ? "" : qsTr("Programs appear here after their first notification")
                Repeater { model: Config.d.notifyApps
                    Rowi { id: na; required property string modelData; label: modelData
                        Btn { size: 32; kind: "fill"; icon: Config.d.mutedApps.includes(na.modelData) ? "notifications_off" : "notifications"; text: Config.d.mutedApps.includes(na.modelData) ? qsTr("No banners") : qsTr("Banners"); onClicked: Config.toggleIn("mutedApps", na.modelData) }
                        Btn { size: 32; kind: "fill"; icon: Config.d.silentApps.includes(na.modelData) ? "volume_off" : "volume_up"; enabled: !Config.d.mutedApps.includes(na.modelData); onClicked: Config.toggleIn("silentApps", na.modelData) } } } }
        } }

        Component { id: searchPage; PageScroll {
            id: sp
            Process { id: pickDir; command: ["/usr/lib/sputnik/pick-file", "folder"]; stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p && !Config.d.searchPlaces.includes(p)) Config.d.searchPlaces = [...(Config.d.searchPlaces.length ? Config.d.searchPlaces : [Config.home]), p] } } }
            Group { title: qsTr("What to find"); note: qsTr("Open the search with %1").arg(Shortcuts.of("search"))
                Repeater { model: [["searchFiles", qsTr("Files")], ["searchFolders", qsTr("Folders")], ["searchRecent", qsTr("Recent files")], ["searchClipboard", qsTr("What you copied")], ["searchHidden", qsTr("Hidden files")]]
                    Rowi { required property var modelData; label: modelData[1]; Toggle { on: Config.d[modelData[0]]; onToggled: v => Config.d[modelData[0]] = v } } } }
            Group { title: qsTr("Where to look"); note: qsTr("Searched only while you type; nothing runs in the background")
                Repeater { model: Config.d.searchPlaces.length ? Config.d.searchPlaces : [Config.home]
                    Rowi { required property string modelData; label: modelData.replace(Config.home, "~"); Btn { visible: Config.d.searchPlaces.length > 0; size: 32; icon: "close"; round: true; onClicked: Config.d.searchPlaces = Config.d.searchPlaces.filter(x => x !== modelData) } } }
                Rowi { label: qsTr("Another folder"); Btn { text: qsTr("Choose…"); kind: "fill"; icon: "add"; onClicked: pickDir.running = true } } }
        } }

        Component { id: keysPage; PageScroll {
            id: kp
            property string q: ""
            property var waiting: null             // the shortcut that is being recorded
            property var asked: null               // { combo, other }: already used by another one
            function wait(k) { waiting = k; asked = null; Shortcuts.capture(k !== null); if (k) catcher.forceActiveFocus() }
            Component.onDestruction: if (waiting) Shortcuts.capture(false)
            Item { id: catcher; width: 1; height: 0
                onActiveFocusChanged: if (!activeFocus && kp.waiting) kp.wait(null)
                Keys.onPressed: e => { if (!kp.waiting) return; e.accepted = true
                    if (e.key === Qt.Key_Escape && e.modifiers === Qt.NoModifier) return kp.wait(null)
                    const c = Shortcuts.read(e), k = kp.waiting; if (!c) return
                    const o = Shortcuts.clash(k, c); kp.wait(null); if (o) kp.asked = { id: k.id, combo: c, other: o }; else Shortcuts.set(k, c) } }
            Row { spacing: 10; width: parent.width
                Field { width: parent.width - rs.width - 10; icon: "search"; hint: qsTr("Search shortcuts"); onEdited: t => kp.q = t.trim().toLowerCase() }
                Btn { id: rs; size: 38; kind: "fill"; icon: "restart_alt"; text: qsTr("Restore all"); enabled: Object.keys(Config.d.keys).length > 0; onClicked: Config.d.keys = ({}) } }
            Repeater { model: Shortcuts.groups
                Group { id: kg; required property var modelData; title: modelData[1]
                    readonly property var mine: Shortcuts.list.filter(k => k.group === modelData[0] && (!kp.q || (k.name + " " + Shortcuts.nice(Shortcuts.keys(k))).toLowerCase().includes(kp.q)))
                    visible: mine.length > 0
                    Repeater { model: kg.mine
                        Rowi { id: kr; required property var modelData; readonly property bool rec: kp.waiting?.id === modelData.id; readonly property bool changed: modelData.id in Config.d.keys; label: modelData.name
                            note: kp.asked?.id === modelData.id ? qsTr("%1 is already used for: %2").arg(Shortcuts.nice(kp.asked.combo)).arg(kp.asked.other.name) : ""
                            Btn { visible: kp.asked?.id === kr.modelData.id; size: 32; kind: "accent"; text: qsTr("Use it here"); onClicked: { const a = kp.asked; kp.asked = null; const m = Object.assign({}, Config.d.keys); m[a.other.id] = ""; m[a.id] = a.combo; Config.d.keys = m } }
                            Btn { size: 32; kind: "fill"; checked: kr.rec; text: kr.rec ? qsTr("Press the keys…") : Shortcuts.nice(Shortcuts.keys(kr.modelData)) || qsTr("Off"); onClicked: kp.wait(kr.rec ? null : kr.modelData) }
                            Btn { size: 32; icon: kr.changed ? "restart_alt" : "close"; round: true; tint: Theme.text2; enabled: kr.changed || Shortcuts.keys(kr.modelData) !== ""; onClicked: Shortcuts.set(kr.modelData, kr.changed ? kr.modelData.def : "") } } } } }
            Group { title: qsTr("In programs"); note: qsTr("These belong to the programs and work everywhere")
                Repeater { model: [["Ctrl + C / X / V", qsTr("Copy, cut, paste")], ["Ctrl + Shift + C / V", qsTr("Copy and paste in the terminal")], ["Ctrl + Z / Y", qsTr("Undo, redo")], ["Ctrl + A", qsTr("Select everything")], ["Ctrl + S", qsTr("Save")], ["Ctrl + F", qsTr("Find")], ["Ctrl + T / W", qsTr("New tab, close tab")], ["F2", qsTr("Rename a file")], [qsTr("Delete"), qsTr("Move a file to the trash")]]
                    Rowi { required property var modelData; label: modelData[1]; height: 34; T { text: modelData[0]; size: 13; dim: true } } } }
        } }

        Component { id: clipPage; PageScroll {
            Group { title: qsTr("Clipboard history")
                Rowi { label: qsTr("Keep a history"); note: qsTr("Open it with %1").arg(Shortcuts.of("clipboard")); Toggle { on: Config.d.clipHistory; onToggled: v => Config.d.clipHistory = v } }
                Rowi { label: qsTr("Include pictures"); Toggle { on: Config.d.clipImages; enabled: Config.d.clipHistory; onToggled: v => Config.d.clipImages = v } }
                Rowi { label: qsTr("Number of entries"); note: qsTr("Pinned entries do not count"); Choice { options: [[25, "25"], [50, "50"], [100, "100"], [300, "300"]]; value: Config.d.clipLimit; onPicked: v => Config.d.clipLimit = v } } }
            Group { title: qsTr("Privacy")
                Rowi { label: qsTr("Keep after signing out"); note: Config.d.clipKeep ? qsTr("Saved in your home folder, readable only by you") : qsTr("Only in memory now: gone when you sign out or restart"); Toggle { on: Config.d.clipKeep; onToggled: v => Config.d.clipKeep = v } }
                Rowi { label: qsTr("Passwords"); note: qsTr("Password managers can mark what they copy as secret; that is never kept") }
                Rowi { label: qsTr("Delete everything now"); note: qsTr("Pinned entries too"); Btn { text: qsTr("Delete"); kind: "danger"; icon: "delete"; onClicked: Quickshell.execDetached(["/usr/lib/sputnik/clip", "wipe"]) } } }
        } }

        Component { id: optimization; PageScroll {
            id: op
            Component.onCompleted: Sys.users++
            Component.onDestruction: Sys.users--
            readonly property real half: (width - 14 - 12) / 2
            component Head: Row { property string icon; property string title; property string note: ""; spacing: 12
                Icon { name: icon; size: 26; color: Theme.dark ? Qt.lighter(Theme.accent, 1.35) : Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                Column { T { anchors.left: parent.left; text: title; size: 15; weight: 620 } T { anchors.left: parent.left; visible: note !== ""; text: note; size: 12; dim: true } } }
            // what is in force now
            Card { width: parent.width; height: 74
                Rectangle { anchors.fill: parent; radius: 14; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.alpha(Theme.accent, 0.10) } GradientStop { position: 1; color: Theme.alpha(Theme.accent, 0.34) } } }
                Head { anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter } icon: "rocket_launch"; title: Perf.names[Perf.profile]; note: Perf.renderer ? Perf.renderer + (Perf.why ? "  ·  " + qsTr(Perf.why) : "") : "" }
                Rectangle { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } height: 32; width: ot.implicitWidth + 34; radius: 10; color: Theme.alpha(Perf.profile === Perf.recommended ? Theme.success : Theme.warning, 0.22); border.width: 1; border.color: Perf.profile === Perf.recommended ? Theme.success : Theme.warning
                    T { id: ot; anchors.centerIn: parent; text: Perf.profile === Perf.recommended ? qsTr("Recommended") : qsTr("Recommended: %1").arg(Perf.names[Perf.recommended]); size: 13; weight: 560 } } }
            Row { width: parent.width; spacing: 12
                Column { width: op.half; spacing: 12
                    Card { width: parent.width; height: 92
                        Head { anchors { left: parent.left; leftMargin: 18; right: lem.left; verticalCenter: parent.verticalCenter } icon: "eco"; title: qsTr("Low-end mode"); note: qsTr("Highest efficiency for very weak computers") }
                        Toggle { id: lem; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } on: Perf.plain; enabled: !Perf.limited && !Perf.safeBoot; onToggled: v => Config.d.profile = v ? "ultra" : "auto" } }
                    Card { width: parent.width; height: 112
                        Head { anchors.left: parent.left; anchors.leftMargin: 18; y: 14; icon: "animation"; title: qsTr("Animation speed"); note: qsTr("Windows, panels and the dock") }
                        Slide { id: ms; anchors.left: parent.left; anchors.leftMargin: 18; y: 64; width: parent.width - 110; from: 0; to: 2; value: Config.d.reduceMotion ? 0 : Config.d.motion; live: false; onDone: v => { Config.d.reduceMotion = false; Config.d.motion = v < 0.2 ? 0 : Math.max(0.5, Math.round(v * 10) / 10) } }
                        T { anchors { right: parent.right; rightMargin: 18; verticalCenter: ms.verticalCenter } text: !Motion.on ? qsTr("Off") : Math.round(Config.d.motion * 100) + " %"; size: 14; weight: 560 } }
                    Card { width: parent.width; height: 112; opacity: Perf.plain ? 0.5 : 1
                        Head { anchors.left: parent.left; anchors.leftMargin: 18; y: 14; icon: "layers"; title: qsTr("Blur quality"); note: Perf.plain ? qsTr("Not used in this profile") : qsTr("Transparency and background blur") }
                        Choice { anchors.left: parent.left; anchors.leftMargin: 18; y: 66; enabled: !Perf.plain; options: [["low", qsTr("Low")], ["medium", qsTr("Medium")], ["high", qsTr("High")]]; value: Config.d.blurQuality || (Perf.profile === "full" ? "high" : "medium"); onPicked: v => Config.d.blurQuality = v } } }
                Column { width: op.half; spacing: 12
                    Card { width: parent.width; height: 178
                        Head { anchors.left: parent.left; anchors.leftMargin: 18; y: 14; icon: "speed"; title: qsTr("Performance profiles"); note: "" }
                        Grid { anchors.left: parent.left; anchors.leftMargin: 14; y: 50; columns: 4; spacing: 8
                            Repeater { model: [["ultra", "eco", qsTr("Ultra Lite"), qsTr("Very weak computers")], ["balanced", "contrast", qsTr("Balanced"), qsTr("Smooth and efficient")], ["full", "bolt", qsTr("Full Glass"), qsTr("Every effect")], ["auto", "auto_mode", qsTr("Automatic"), qsTr("Chosen for you")]]
                                Rectangle { required property var modelData
                                    readonly property bool on: Config.d.profile === modelData[0] || (modelData[0] === "ultra" && Config.d.profile === "lite")
                                    readonly property bool can: !Perf.safeBoot && !(Perf.limited && (modelData[0] === "full" || modelData[0] === "balanced"))
                                    width: (op.half - 28 - 24) / 4; height: 116; radius: 13; opacity: can ? 1 : 0.4
                                    color: on ? Theme.alpha(Theme.accent, 0.42) : pt.hot ? Theme.hover : Theme.fill; border.width: on ? 2 : 1; border.color: on ? Qt.lighter(Theme.accent, 1.25) : Theme.alpha(Theme.line, 0.22)
                                    Column { anchors.centerIn: parent; width: parent.width - 10; spacing: 5
                                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: modelData[1]; size: 24 }
                                        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData[2]; size: 13; weight: 600 }
                                        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData[3]; size: 10.5; dim: true; wrapMode: Text.Wrap; maximumLineCount: 2 } }
                                    Tap { id: pt; anchors.fill: parent; enabled: can; onClicked: Config.d.profile = modelData[0] } } } } }
                    Card { width: parent.width; height: 150
                        Head { anchors.left: parent.left; anchors.leftMargin: 18; y: 14; icon: "monitor"; title: qsTr("Resource monitor"); note: "" }
                        Row { anchors.left: parent.left; anchors.leftMargin: 14; y: 50; spacing: 8
                            Repeater { model: [["memory", "CPU", Math.round(Sys.cpu * 100) + " %", Sys.cpu], ["memory_alt", "RAM", (Sys.memUsed / 1048576).toFixed(2) + qsTr(" GB"), Sys.mem], ["hard_drive", qsTr("Disk"), Sys.rootDisk ? Math.round(Sys.rootDisk.used / Sys.rootDisk.size * 100) + " %" : "–", Sys.rootDisk ? Sys.rootDisk.used / Sys.rootDisk.size : 0]]
                                Rectangle { required property var modelData; width: (op.half - 28 - 16) / 3; height: 84; radius: 12; color: Theme.fill
                                    Row { anchors.left: parent.left; anchors.leftMargin: 12; y: 11; spacing: 8; Icon { name: modelData[0]; size: 17; color: Theme.text2 } T { text: modelData[1]; size: 12; dim: true } }
                                    T { anchors.left: parent.left; anchors.leftMargin: 12; y: 33; text: modelData[2]; size: 18; weight: 620 } Meter { anchors.left: parent.left; anchors.leftMargin: 12; y: 64; width: parent.width - 24; height: 5; value: modelData[3] } } } } } } }
            Group { id: cg; title: qsTr("Storage cleanup"); property string msg: ""; property string size: ""
                Run { id: scan; auto: true; command: ["/usr/lib/sputnik/cleanup", "scan"]; onDone: (o, c) => cg.size = o.trim() }
                Run { id: wipe; onDone: (o, c) => { cg.msg = c === 0 ? qsTr("Freed %1").arg(o.trim()) : qsTr("Not changed"); scan.go() } }
                Rowi { label: qsTr("Temporary files, thumbnails and old packages"); note: cg.msg || (cg.size ? qsTr("%1 can be removed").arg(cg.size) : ""); Btn { text: qsTr("Clean now"); icon: "delete"; kind: "fill"; enabled: !wipe.running; onClicked: wipe.go(["/usr/lib/sputnik/cleanup", "clean"]) } }
                Rowi { label: qsTr("Clean up every week"); note: qsTr("Only your own thumbnails and temporary files"); Run { id: tmr; auto: true; property bool on: false; command: ["systemctl", "--user", "is-enabled", "sputnik-cleanup.timer"]; onDone: (o, c) => on = c === 0 } Run { id: tset; onDone: tmr.go(["systemctl", "--user", "is-enabled", "sputnik-cleanup.timer"]) } Toggle { on: tmr.on; onToggled: v => tset.go(["systemctl", "--user", v ? "enable" : "disable", "--now", "sputnik-cleanup.timer"]) } } }
            Group { title: qsTr("More")
                Rowi { label: qsTr("Freeze Behind"); note: qsTr("Pauses desktop widgets while a program fills the screen"); Toggle { on: Config.d.freezeBehind; onToggled: v => Config.d.freezeBehind = v } }
                Rowi { label: qsTr("Older X11 programs"); note: qsTr("Automatic saves about 60 MB in Ultra Lite. Changes at the next sign-in"); Choice { options: [["auto", qsTr("Automatic")], ["on", qsTr("Always")], ["off", qsTr("Never")]]; value: Config.d.xwayland; onPicked: v => Config.d.xwayland = v } }
                Rowi { label: qsTr("Resource Inspector"); note: qsTr("Which programs and services use the most"); Btn { text: qsTr("Open"); kind: "fill"; onClicked: Actions.app("mission", "inspector") } } }
        } }

        Component { id: language; PageScroll {
            Group { title: qsTr("Interface language")
                Row { spacing: 12; bottomPadding: 10
                    Repeater { model: [["en", "English", qsTr("Left to right")], ["ar", "العربية", "من اليمين إلى اليسار"]]
                        Rectangle { required property var modelData; readonly property bool on: Lang.code === modelData[0]; width: 230; height: 74; radius: 14; color: on ? Theme.alpha(Theme.accent, 0.45) : lt.hot ? Theme.hover : Theme.fill; border.width: on ? 2 : 1; border.color: on ? Qt.lighter(Theme.accent, 1.25) : Theme.alpha(Theme.line, 0.25)
                            Column { anchors.centerIn: parent; T { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; size: 18; weight: 620 } T { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[2]; size: 12; dim: true } }
                            Tap { id: lt; anchors.fill: parent; onClicked: Lang.set(modelData[0]) } } } }
                T { visible: !Lang.ready; width: parent.width; text: qsTr("Translations could not be loaded on this system."); size: 12; color: Theme.warning; height: 28 }
                Rowi { label: qsTr("Arabic-Indic digits in dates"); note: "٠١٢٣٤٥٦٧٨٩"; visible: Lang.rtl; Toggle { on: Config.d.arabicDigits; onToggled: v => Config.d.arabicDigits = v } }
                T { width: parent.width; text: qsTr("Programs use the new language when they are opened next"); size: 12; dim: true; height: 28 } }
            Group { title: qsTr("Keyboard")
                Rowi { label: qsTr("English and Arabic"); note: qsTr("Adds the Arabic keyboard next to English"); Toggle { on: Config.d.kbLayout.split(",").includes("ara"); onToggled: v => Config.d.kbLayout = v ? (Config.d.kbLayout.split(",")[0] === "ara" ? "us,ara" : Config.d.kbLayout + ",ara") : Config.d.kbLayout.split(",").filter(x => x !== "ara").join(",") || "us" } }
                Rowi { visible: Config.d.kbLayout.includes(","); label: qsTr("Switch layouts with"); Choice { options: [["grp:alt_shift_toggle", "Alt + Shift"], ["grp:caps_toggle", qsTr("Caps Lock")]]; value: Config.d.kbSwitch; onPicked: v => Config.d.kbSwitch = v } } }
            Group { title: qsTr("Fonts")
                Repeater { model: ["Inter", "Noto Sans"].concat(Qt.fontFamilies().filter(f => /^(Roboto|Ubuntu|Cantarell|Open Sans|Fira Sans)$/.test(f)))
                    Rowi { required property string modelData; label: ""; T { text: modelData + "  Aa Bb 123"; font.family: modelData; size: 16; width: 420 } Btn { icon: Config.d.font === modelData ? "radio_button_checked" : "radio_button_unchecked"; size: 34; tint: Config.d.font === modelData ? Theme.accent : Theme.text2; onClicked: Config.d.font = modelData } } } }
            Group { title: qsTr("Arabic font"); note: qsTr("Changes after the next sign-in")
                Repeater { model: ["Noto Sans Arabic", "IBM Plex Sans Arabic"]
                    Rowi { required property string modelData; label: ""; T { text: "أهلاً بك في سبوتنيك ١٢٣  " + modelData; font.family: modelData; size: 16; width: 460 } Btn { icon: Config.d.fontArabic === modelData ? "radio_button_checked" : "radio_button_unchecked"; size: 34; tint: Config.d.fontArabic === modelData ? Theme.accent : Theme.text2; onClicked: { Config.d.fontArabic = modelData; Quickshell.execDetached(["/usr/lib/sputnik/set-arabic-font", modelData]) } } } }
                Rowi { label: qsTr("Text size"); Num { from: 0.8; to: 1.4; value: Config.d.fontScale; factor: 100; unit: "%"; onMoved: v => Config.d.fontScale = Math.round(v * 20) / 20 } } }
        } }

        Component { id: boot; PageScroll {
            id: bt
            property string times: ""
            Run { auto: true; command: ["systemd-analyze", "time"]; onDone: (o, c) => bt.times = o.trim().split("\n")[0].replace(/^.*= /, "") }
            Card { width: parent.width; height: width * 0.42; clip: true
                Rectangle { anchors.fill: parent; radius: 14; color: "#000" }
                Round { anchors { fill: parent; margins: 1 } radius: 13; source: "file://" + Config.d.wallpaper; px: 900; opacity: 0.32 }
                Column { anchors.centerIn: parent; spacing: 8
                    Star { dim: 74; anchors.horizontalCenter: parent.horizontalCenter }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "SPUTNIK OS"; color: "#f4f7ff"; font.family: Theme.font; font.pixelSize: 30; font.letterSpacing: 6 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "ZERO GRAVITY"; color: "#a9bed4"; font.family: Theme.font; font.pixelSize: 13; font.letterSpacing: 5 } } }
            Group { title: qsTr("Boot experience")
                Rowi { label: qsTr("Start-up time of this session"); T { text: bt.times || "–"; size: 13; dim: true } }
                Rowi { label: qsTr("The animation never slows the start"); note: qsTr("It ends the moment the system is ready") }
                Rowi { label: qsTr("Safe graphics and verbose start"); note: qsTr("Choose them in the boot menu before Sputnik starts") } }
        } }

        Component { id: icons; PageScroll {
            id: ip
            property var themes: []
            Process { running: true; command: ["sh", "-c", "for d in /usr/share/icons/*/ ~/.local/share/icons/*/; do [ -f \"$d/index.theme\" ] && grep -q '^Directories' \"$d/index.theme\" && basename \"$d\"; done | grep -vE '^(hicolor|default|.*[Cc]ursor.*)$' | sort -u"]; stdout: StdioCollector { onStreamFinished: ip.themes = text.trim().split("\n") } }
            function use(n) { Config.d.iconTheme = n; Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", n]) }
            Group { title: qsTr("Icon style"); note: qsTr("Open programs change when they are opened next")
                Grid { width: parent.width; columns: 3; spacing: 12; bottomPadding: 10
                    Repeater { model: [["Sputnik", qsTr("Sputnik Glass")], ["Sputnik-Classic", qsTr("Sputnik Classic")], ["Sputnik-Minimal", qsTr("Sputnik Minimal")], ["Sputnik-Neon", qsTr("Sputnik Neon")], ["Sputnik-Mono", qsTr("Sputnik Monochrome")]]
                        Rectangle { id: ic; required property var modelData; readonly property bool on: Config.d.iconTheme === modelData[0]
                            width: (parent.width - 24) / 3; height: 118; radius: 14; color: it.hot ? Theme.hover : Theme.fill; border.width: on ? 2.5 : 1; border.color: on ? Theme.accent : Theme.line
                            Row { anchors.horizontalCenter: parent.horizontalCenter; y: 18; spacing: 8
                                Repeater { model: ["apps/sputnik-mission", "apps/thunar", "apps/sputnik-images", "apps/sputnik-settings"]; Image { required property string modelData; width: 44; height: 44; sourceSize: Qt.size(88, 88); source: "file:///usr/share/icons/" + ic.modelData[0] + "/scalable/" + modelData + ".svg" } } }
                            T { anchors.horizontalCenter: parent.horizontalCenter; y: 80; text: ic.modelData[1]; size: 13; weight: ic.on ? 640 : 500 }
                            Tap { id: it; anchors.fill: parent; onClicked: ip.use(ic.modelData[0]) } } } } }
            Group { title: qsTr("Other icon themes"); visible: others.count > 0
                Repeater { id: others; model: ip.themes.filter(t => t && !/^Sputnik/.test(t)); Rowi { required property string modelData; label: modelData; Btn { icon: Config.d.iconTheme === modelData ? "radio_button_checked" : "radio_button_unchecked"; size: 34; tint: Config.d.iconTheme === modelData ? Theme.accent : Theme.text2; onClicked: ip.use(modelData) } } } }
            Group { title: qsTr("Cursor")
                Rowi { label: qsTr("Size"); Choice { options: [[20, qsTr("Small")], [24, qsTr("Normal")], [32, qsTr("Large")], [48, qsTr("Huge")]]; value: Config.d.cursorSize; onPicked: v => { Config.d.cursorSize = v; Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "cursor-size", String(v)]) } } } }
        } }

        Component { id: dock; PageScroll {
            Group { title: qsTr("Dock")
                Rowi { label: qsTr("Position"); Choice { options: [["left", qsTr("Left")], ["bottom", qsTr("Bottom")], ["right", qsTr("Right")]]; value: Config.d.dockEdge; onPicked: v => Config.d.dockEdge = v } }
                Rowi { label: qsTr("Icon size"); Num { from: 32; to: 64; value: Config.d.dockIcon; unit: qsTr(" px"); onMoved: v => Config.d.dockIcon = Math.round(v / 2) * 2 } }
                Rowi { label: qsTr("Magnify icons near the pointer"); Toggle { on: Config.d.dockMagnify; onToggled: v => Config.d.dockMagnify = v } }
                Rowi { label: qsTr("Magnification"); visible: Config.d.dockMagnify; Num { from: 1.05; to: 1.6; value: Config.d.dockZoom; factor: 100; unit: "%"; onMoved: v => Config.d.dockZoom = Math.round(v * 50) / 50 } }
                Rowi { label: qsTr("Space between icons"); Num { from: 0; to: 24; value: Config.d.dockGap; unit: qsTr(" px"); onMoved: v => Config.d.dockGap = Math.round(v) } }
                Rowi { label: qsTr("Glass background"); Toggle { on: Config.d.dockGlass; onToggled: v => Config.d.dockGlass = v } }
                Rowi { label: qsTr("Open programs are marked with"); Choice { options: [["dots", qsTr("Dots")], ["line", qsTr("A line")], ["none", qsTr("Nothing")]]; value: Config.d.dockDots; onPicked: v => Config.d.dockDots = v } }
                Rowi { label: qsTr("Hide automatically"); Toggle { on: Config.d.dockAutohide; onToggled: v => Config.d.dockAutohide = v } } }
            Group { title: qsTr("Pinned applications"); note: qsTr("Drag icons in the dock to reorder them")
                Repeater { model: Config.d.dockApps
                    Rowi { required property string modelData; required property int index; readonly property var e: Apps.byId(modelData); label: e ? Apps.title(e) : modelData + qsTr(" (not installed)")
                        Btn { icon: "arrow_upward"; size: 32; enabled: index > 0; onClicked: { const l = [...Config.d.dockApps]; l.splice(index, 1); l.splice(index - 1, 0, modelData); Config.d.dockApps = l } }
                        Btn { icon: "close"; size: 32; onClicked: Config.toggleIn("dockApps", modelData) } } } }
            Group { title: qsTr("Add an application")
                Flow { width: parent.width; spacing: 8; bottomPadding: 8; Repeater { model: Apps.all.filter(a => !Config.d.dockApps.includes(a.id)); Btn { required property var modelData; text: Apps.title(modelData); icon: "add"; kind: "fill"; size: 32; onClicked: Config.toggleIn("dockApps", modelData.id) } } } }
        } }

        Component { id: bar; PageScroll {
            Group { title: qsTr("Show in the top bar")
                Repeater { model: [["barWorkspaces", qsTr("Workspaces")], ["barTitle", qsTr("Window title and buttons")], ["barStats", qsTr("Processor and memory")], ["barWeather", qsTr("Weather")], ["barTray", qsTr("Tray icons")]]
                    Rowi { required property var modelData; label: modelData[1]; Toggle { on: Config.d[modelData[0]]; onToggled: v => Config.d[modelData[0]] = v } } } }
            Group { title: qsTr("Size"); Rowi { label: qsTr("Height"); Num { from: 30; to: 54; value: Config.d.barHeight; unit: qsTr(" px"); onMoved: v => Config.d.barHeight = Math.round(v) } } }
            Group { title: qsTr("Clock"); Rowi { label: qsTr("24-hour time"); Toggle { on: Config.d.clock24; onToggled: v => Config.d.clock24 = v } }
                Rowi { label: qsTr("Date"); Choice { options: [["ddd, d MMM", Time.fmt(Time.now, "ddd, d MMM")], ["d MMM yyyy", Time.fmt(Time.now, "d MMM yyyy")], ["dd/MM", Time.fmt(Time.now, "dd/MM")], ["", qsTr("Hide")]]; value: Config.d.barDate; onPicked: v => Config.d.barDate = v } }
                Rowi { visible: Net.hasBattery; label: qsTr("Battery percentage"); Toggle { on: Config.d.barBattery; onToggled: v => Config.d.barBattery = v } } }
        } }

        Component { id: widgets; PageScroll {
            id: wg
            property var found: []
            Group { title: qsTr("Desktop widgets")
                Rowi { label: qsTr("Show widgets"); Toggle { on: Config.d.showWidgets; onToggled: v => Config.d.showWidgets = v } }
                Rowi { label: qsTr("Snap to a grid"); Toggle { on: Config.d.snapWidgets; onToggled: v => Config.d.snapWidgets = v } }
                Rowi { label: qsTr("A layout for each workspace"); note: qsTr("Edit the desktop on a workspace to give it its own"); Toggle { on: Config.d.widgetsPerWs; onToggled: v => Config.d.widgetsPerWs = v } }
                Rowi { label: qsTr("Lock all widgets"); Toggle { on: Config.d.widgetsLocked; onToggled: v => Config.d.widgetsLocked = v } }
                Rowi { label: qsTr("Layout"); Choice { options: Widgets.layouts.map(l => [l.id, l.name]); onPicked: v => Widgets.commit(Widgets.arrange(Widgets.layouts.find(l => l.id === v).list)) } }
                Rowi { label: qsTr("Arrange them on the desktop"); note: qsTr("Right-click the desktop, then Edit desktop and widgets"); Btn { text: qsTr("Edit now"); kind: "fill"; onClicked: { Quickshell.execDetached(["sputnik-ipc", "desktop", "edit"]); Qt.quit() } } Btn { text: qsTr("Reset"); kind: "fill"; onClicked: Widgets.reset() } } }
            Group { title: qsTr("Add a widget")
                Flow { width: parent.width; spacing: 8; bottomPadding: 8; Repeater { model: Widgets.catalog; Btn { required property var modelData; text: modelData.name; icon: modelData.icon; kind: "fill"; size: 34; checked: Widgets.current.some(w => w.type === modelData.type); onClicked: { const w = Widgets.current.find(x => x.type === modelData.type); if (w) Widgets.remove(w.id); else Widgets.add(modelData.type) } } } } }
            Group { title: qsTr("Weather"); note: qsTr("Open-Meteo, contacted only while this is on")
                Rowi { label: qsTr("Show weather"); Toggle { on: Config.d.weatherEnabled; onToggled: v => Config.d.weatherEnabled = v } }
                Rowi { label: qsTr("Place"); note: Config.d.weatherPlace || qsTr("Not chosen yet"); Field { id: wq; width: 240; icon: "search"; hint: qsTr("Search for a town"); onAccepted: t => Weather.find(t, r => wg.found = r) } Btn { text: qsTr("Find"); kind: "fill"; onClicked: Weather.find(wq.text, r => wg.found = r) } }
                Repeater { model: wg.found; Rowi { required property var modelData; label: modelData.name + (modelData.admin1 ? ", " + modelData.admin1 : "") + ", " + (modelData.country ?? ""); height: 38; Btn { text: qsTr("Use"); kind: "accent"; size: 30; onClicked: { Config.d.weatherLat = modelData.latitude; Config.d.weatherLon = modelData.longitude; Config.d.weatherPlace = modelData.name + (modelData.country_code ? ", " + modelData.country_code : ""); Config.d.weatherEnabled = true; wg.found = [] } } } }
                Rowi { label: qsTr("Celsius"); Toggle { on: Config.d.celsius; onToggled: v => Config.d.celsius = v } } }
            Group { title: qsTr("Habits")
                Repeater { model: Local.d.habits
                    Rowi { required property var modelData; required property int index; label: modelData.name; note: qsTr("Goal: ") + modelData.goal + " " + modelData.unit + qsTr(" a day")
                        Btn { icon: "remove"; size: 32; kind: "fill"; onClicked: Local.d.habits = Local.d.habits.map((h, i) => i === index ? Object.assign({}, h, { goal: Math.max(1, h.goal - 1) }) : h) }
                        Btn { icon: "add"; size: 32; kind: "fill"; onClicked: Local.d.habits = Local.d.habits.map((h, i) => i === index ? Object.assign({}, h, { goal: h.goal + 1 }) : h) }
                        Btn { icon: "delete"; size: 32; onClicked: Local.d.habits = Local.d.habits.filter((h, i) => i !== index) } } }
                Rowi { label: qsTr("New habit"); Field { width: 200; hint: qsTr("Reading, stretching…"); onAccepted: t => { if (t.trim()) { Local.d.habits = [...Local.d.habits, { name: t.trim(), unit: "times", goal: 3, icon: "check_circle" }]; text = "" } } } } }
        } }

        Component { id: scenes; PageScroll {
            Group { title: qsTr("Mission Scenes"); note: qsTr("Changes the desktop around your work. Open programs are never closed")
                Repeater { model: Scenes.all
                    Rowi { required property var modelData; label: modelData.name; note: modelData.note
                        Btn { visible: String(modelData.id).startsWith("user-"); icon: "delete"; size: 34; onClicked: Local.d.scenes = Local.d.scenes.filter(s => s.id !== modelData.id) }
                        Btn { text: Config.d.scene === modelData.id ? qsTr("Leave") : qsTr("Start"); icon: modelData.icon; kind: Config.d.scene === modelData.id ? "accent" : "fill"; size: 34; onClicked: Quickshell.execDetached(["sputnik-ipc", "desktop", "scene", Config.d.scene === modelData.id ? "none" : modelData.id]) } } }
                Rowi { label: qsTr("Save the desktop as it is now"); Field { id: sn; width: 190; hint: qsTr("Scene name"); onAccepted: t => { if (t) { Scenes.saveCurrent(t); text = "" } } } Btn { text: qsTr("Save"); kind: "fill"; onClicked: if (sn.text) { Scenes.saveCurrent(sn.text); sn.text = "" } } } }
        } }

        Component { id: lock; PageScroll {
            Group { title: qsTr("Clock"); Rowi { label: qsTr("Layout"); Choice { options: [["stacked", qsTr("Stacked")], ["inline", qsTr("One line")], ["analog", qsTr("Analog")]]; value: Config.d.lockClock; onPicked: v => Config.d.lockClock = v } } }
            Group { title: qsTr("Background")
                Process { id: lp; command: ["/usr/lib/sputnik/pick-file", "image"]; stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) Config.d.lockWallpaper = p } } }
                Rowi { label: qsTr("Picture"); note: Config.d.lockWallpaper ? Config.d.lockWallpaper.split("/").pop() : qsTr("Same as the desktop"); Btn { text: qsTr("Choose…"); kind: "fill"; onClicked: lp.running = true } Btn { text: qsTr("Use the desktop's"); kind: "fill"; visible: Config.d.lockWallpaper !== ""; onClicked: Config.d.lockWallpaper = "" } }
                Rowi { label: qsTr("Blur"); Toggle { on: Config.d.lockBlur; onToggled: v => Config.d.lockBlur = v } }
                Rowi { label: qsTr("Show which programs sent notifications"); note: qsTr("Names only, never their text"); Toggle { on: Config.d.lockNotifications; onToggled: v => Config.d.lockNotifications = v } }
                Rowi { label: qsTr("Always-on clock"); note: qsTr("After 30 seconds only the clock stays, on black"); Toggle { on: Config.d.lockAod; onToggled: v => Config.d.lockAod = v } } }
            Group { title: qsTr("When idle")
                Rowi { label: qsTr("Lock after"); Choice { options: [[5, "5 min"], [10, "10 min"], [30, "30 min"], [0, qsTr("Never")]]; value: Config.d.idleLock; onPicked: v => Config.d.idleLock = v } }
                Rowi { label: qsTr("Turn the screen off after"); Choice { options: [[10, "10 min"], [15, "15 min"], [30, "30 min"], [0, qsTr("Never")]]; value: Config.d.idleScreen; onPicked: v => Config.d.idleScreen = v } }
                Rowi { label: qsTr("Try it"); Btn { text: qsTr("Lock now"); kind: "fill"; onClicked: Quickshell.execDetached(["sputnik-ipc", "lock", "lock"]) } } }
        } }

        Component { id: motion; PageScroll {
            Group { title: qsTr("Animations")
                Rowi { label: qsTr("Speed"); Choice { options: [[0.7, qsTr("Relaxed")], [1, qsTr("Normal")], [1.5, qsTr("Fast")], [0, qsTr("Off")]]; value: Config.d.motion; onPicked: v => Config.d.motion = v } }
                Rowi { label: qsTr("Springs"); note: qsTr("How much windows and panels overshoot"); Choice { options: [[0, qsTr("Calm")], [0.6, qsTr("Gentle")], [1, qsTr("Springy")]]; value: Config.d.bounce; onPicked: v => Config.d.bounce = v } }
                Rowi { label: qsTr("Reduce motion"); note: qsTr("Turns every animation off"); Toggle { on: Config.d.reduceMotion; onToggled: v => Config.d.reduceMotion = v } } }
            Group { title: qsTr("Preview")
                Item { width: parent.width; height: 110
                    Rectangle { id: ball; width: 64; height: 64; radius: 18; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter; x: pm.go ? parent.width - 64 : 0; Behavior on x { NumberAnimation { duration: 700 * Motion.k; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } } Star { dim: 34; hi: "#fff"; lo: "#ffe4e7"; anchors.centerIn: parent } }
                    MouseArea { id: pm; property bool go: false; anchors.fill: parent; onClicked: go = !go } T { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } text: qsTr("Click to play"); size: 12; dim: true } } }
        } }

        Component { id: display; PageScroll {
            Group { title: qsTr("Display"); note: (win.screen?.width ?? 0) + " × " + (win.screen?.height ?? 0)
                Rowi { label: qsTr("Scaling"); note: qsTr("Makes everything larger"); Choice { options: [[0, qsTr("Auto")], [1, "100%"], [1.25, "125%"], [1.5, "150%"], [2, "200%"]]; value: Config.d.displayScale; onPicked: v => Config.d.displayScale = v } }
                Rowi { label: qsTr("Night light"); note: qsTr("Warmer colours in the evening"); Toggle { on: Config.d.nightLight; onToggled: v => Config.d.nightLight = v } }
                Rowi { label: qsTr("Night light warmth"); Num { from: 2500; to: 6000; value: Config.d.nightTemp; unit: " K"; onMoved: v => Config.d.nightTemp = Math.round(v / 100) * 100 } } }
            Group { title: qsTr("Keyboard")
                Rowi { label: qsTr("Layout"); note: qsTr("Several, separated by commas"); Field { width: 160; text: Config.d.kbLayout; hint: "us"; onAccepted: t => { if (/^[a-z,]+$/.test(t)) Config.d.kbLayout = t } } }
                Rowi { visible: Config.d.kbLayout.includes(","); label: qsTr("Switch layouts with"); Choice { options: [["grp:alt_shift_toggle", "Alt + Shift"], ["grp:win_space_toggle", "Super + Space"], ["grp:caps_toggle", qsTr("Caps Lock")]]; value: Config.d.kbSwitch; onPicked: v => Config.d.kbSwitch = v } }
                Flow { width: parent.width; spacing: 8; bottomPadding: 8; Repeater { model: [["us", qsTr("English (US)")], ["gb", qsTr("English (UK)")], ["us,ara", qsTr("English + Arabic")], ["de", qsTr("German")], ["fr", qsTr("French")], ["es", qsTr("Spanish")], ["us,ru", qsTr("English + Russian")], ["in", qsTr("Indian")]]; Btn { required property var modelData; text: modelData[1]; kind: "fill"; size: 32; checked: Config.d.kbLayout === modelData[0]; onClicked: Config.d.kbLayout = modelData[0] } } } }
        } }

        Component { id: access; PageScroll {
            Group { title: qsTr("Seeing")
                Rowi { label: qsTr("Larger text"); Toggle { on: Config.d.largeText; onToggled: v => Config.d.largeText = v } }
                Rowi { label: qsTr("High contrast"); note: qsTr("Stronger text, borders and glass"); Toggle { on: Config.d.highContrast; onToggled: v => Config.d.highContrast = v } }
                Rowi { label: qsTr("Large pointer"); Toggle { on: Config.d.cursorSize >= 32; onToggled: v => Config.d.cursorSize = v ? 40 : 24 } } }
            Group { title: qsTr("Motion"); Rowi { label: qsTr("Reduce motion"); Toggle { on: Config.d.reduceMotion; onToggled: v => Config.d.reduceMotion = v } } }
        } }

        Component { id: profiles; PageScroll {
            id: pf
            property string msg: ""
            Process { id: io; stdout: StdioCollector { id: ioOut } stderr: StdioCollector { id: ioErr } onExited: c => pf.msg = c === 0 ? ioOut.text.trim() : ioErr.text.trim() || qsTr("That did not work") }
            Process { id: pickf; command: ["/usr/lib/sputnik/pick-file", "any"]; stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) { io.command = ["sputnik", "desktop", "import", p]; io.running = true } } } }
            Group { title: qsTr("Appearance profiles"); note: pf.msg
                Rowi { label: qsTr("Export"); note: qsTr("Saves look, dock and widgets to a file in Documents"); Btn { text: qsTr("Export"); kind: "fill"; icon: "save"; onClicked: { Config.flush(); io.command = ["sputnik", "desktop", "export"]; io.running = true } } }
                Rowi { label: qsTr("Import"); note: qsTr("Your current settings are kept as a backup"); Btn { text: qsTr("Choose a file…"); kind: "fill"; icon: "upload"; onClicked: pickf.running = true } } }
            Group { title: qsTr("Start over")
                Rowi { label: qsTr("Restore all defaults"); note: qsTr("Keeps notes, tasks and files"); Btn { property bool sure: false; text: sure ? qsTr("Press again to restore") : qsTr("Restore"); kind: sure ? "accent" : "fill"; onClicked: { if (!sure) { sure = true; return } io.command = ["sputnik", "desktop", "reset"]; io.running = true; sure = false } } } }
        } }
    }
}
