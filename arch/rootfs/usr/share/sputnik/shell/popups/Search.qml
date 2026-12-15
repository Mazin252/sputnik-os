import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.ui

// Universal search: apps, settings, files, bookmarks, calculator, commands.
Popup {
    id: pop
    name: "search"
    pw: 680
    ph: Math.min(560, 76 + (item ? item.listHeight : 0))
    anchors.top: true
    margins.top: 150
    content: Item {
        id: root
        property string q: ""
        property int sel: 0
        property var files: []
        property var folders: []
        readonly property real listHeight: lv.contentHeight + (lv.count ? 12 : 0)
        readonly property var settingsPages: [[qsTr("Wallpapers"), "wallpaper", "wallpapers"], [qsTr("Themes"), "palette", "themes"], [qsTr("Accent colors"), "palette", "colors"], [qsTr("Glass and blur"), "blur_on", "glass"], [qsTr("Windows"), "web_asset", "windows"], [qsTr("Dock"), "dock_to_bottom", "dock"], [qsTr("Top bar"), "toolbar", "bar"], [qsTr("Widgets"), "widgets", "widgets"], [qsTr("Weather"), "partly_cloudy_day", "widgets"], [qsTr("Animations"), "animation", "motion"], [qsTr("Performance profile"), "speed", "motion"], [qsTr("Fonts"), "text_fields", "fonts"], [qsTr("Icons and cursor"), "mouse", "icons"], [qsTr("Lock screen"), "lock", "lock"], [qsTr("Display scaling"), "monitor", "display"], [qsTr("Keyboard layout"), "keyboard", "display"], [qsTr("Accessibility"), "accessibility_new", "access"], [qsTr("Profiles"), "save", "profiles"], [qsTr("Keyboard shortcuts"), "keyboard", "keys"], [qsTr("Clipboard"), "content_paste", "clipboard"], [qsTr("Notifications"), "notifications", "notify"], [qsTr("Search"), "search", "search"], [qsTr("Language and fonts"), "language", "language"], [qsTr("Mission Scenes"), "target", "scenes"], [qsTr("Boot experience"), "power_settings_new", "boot"]]
        readonly property var commands: [[qsTr("Lock the screen"), "lock", () => LockState.locking = true], [qsTr("Take a screenshot"), "screenshot_monitor", () => Actions.screenshot("full")], [qsTr("Screenshot of an area"), "crop", () => Actions.screenshot("region")], [qsTr("Record the screen"), "videocam", () => Actions.record()], [qsTr("Log out"), "logout", () => Panels.show("power")], [qsTr("Restart"), "restart_alt", () => Panels.show("power")], [qsTr("Shut down"), "power_settings_new", () => Panels.show("power")], [qsTr("Edit desktop"), "widgets", () => Panels.editing = true], [qsTr("Do not disturb"), "notifications_off", () => Config.d.dnd = !Config.d.dnd], [qsTr("Workspace overview"), "grid_view", () => Panels.show("overview")], [qsTr("Mission Control"), "speed", () => Actions.app("mission")], [qsTr("Update the system"), "update", () => Actions.app("software", "updates")]]
        function calc(t) {
            if (!/^[\d\s.,+\-*\/()%^]+$/.test(t) || !/\d/.test(t) || !/[+\-*\/^%]/.test(t)) return null
            // small recursive-descent evaluator: no code is executed
            const s = t.replace(/\s+/g, "").replace(/,/g, "."); let i = 0
            const p = {}
            p.num = () => { const m = /^\d*\.?\d+/.exec(s.slice(i)); if (!m) throw 0; i += m[0].length; return +m[0] }
            p.atom = () => { if (s[i] === "-") { i++; return -p.atom() } if (s[i] === "+") { i++; return p.atom() } let v; if (s[i] === "(") { i++; v = p.sum(); if (s[i] !== ")") throw 0; i++ } else v = p.num(); if (s[i] === "%" && !/[\d(]/.test(s[i + 1] ?? "")) { i++; v /= 100 } return v }
            p.pow = () => { const b = p.atom(); if (s[i] === "^") { i++; return Math.pow(b, p.pow()) } return b }
            p.mul = () => { let v = p.pow(); while ("*/%".includes(s[i] ?? "x")) { const o = s[i++], r = p.pow(); v = o === "*" ? v * r : o === "/" ? v / r : v % r } return v }
            p.sum = () => { let v = p.mul(); while ("+-".includes(s[i] ?? "x")) { const o = s[i++], r = p.mul(); v = o === "+" ? v + r : v - r } return v }
            try { const v = p.sum(); return i === s.length && isFinite(v) ? +v.toPrecision(12) : null } catch (e) { return null }
        }
        readonly property var results: {
            const r = [], t = q.trim(), l = t.toLowerCase()
            const add = (cat, name, sub, icon, run, app) => r.push({ cat: cat, name: name, sub: sub, icon: icon, run: run, app: app ?? "" })
            if (!t) {
                for (const id of Config.d.recents.slice(0, 5)) { const a = Apps.byId(id); if (a) add(qsTr("Recent"), Apps.title(a), a.genericName || qsTr("Application"), "", () => Apps.launch(a), a.icon) }
                for (const b of Config.d.bookmarks) add(qsTr("Bookmarks"), b.name, b.path, "bookmark", () => Apps.run(["xdg-open", b.path]))
                if (Config.d.searchRecent) for (const f of RecentFiles.list.slice(0, 5)) add(qsTr("Recent files"), f.split("/").pop(), f.replace(Config.home, "~"), "history", () => Apps.run(["xdg-open", f]))
                return r
            }
            const c = calc(t); if (c !== null) add(qsTr("Calculator"), String(c), qsTr("Press Enter to copy"), "calculate", () => Quickshell.clipboardText = String(c))
            for (const a of Apps.search(t).slice(0, 6)) add(qsTr("Applications"), Apps.title(a), a.genericName || a.comment || qsTr("Application"), "", () => Apps.launch(a), a.icon)
            // what programs offer besides opening: "New window", "New private window" ...
            if (l.length > 2) for (const a of Apps.all) for (const x of a.actions ?? []) if ((x.name + " " + Apps.title(a)).toLowerCase().includes(l) && r.filter(y => y.cat === qsTr("Actions")).length < 4) add(qsTr("Actions"), x.name, Apps.title(a), "", () => x.execute(), a.icon)
            for (const s of settingsPages) if (s[0].toLowerCase().includes(l)) add(qsTr("Settings"), s[0], qsTr("Personalization"), s[1], () => Actions.app("settings", s[2]))
            for (const k of commands) if (k[0].toLowerCase().includes(l)) add(qsTr("Commands"), k[0], "Sputnik", k[1], k[2])
            for (const s of Config.d.shortcuts) if (s.name.toLowerCase().includes(l)) add(qsTr("Shortcuts"), s.name, s.command, "bolt", () => Apps.run(["sh", "-c", s.command]))
            for (const b of Config.d.bookmarks) if (b.name.toLowerCase().includes(l)) add(qsTr("Bookmarks"), b.name, b.path, "bookmark", () => Apps.run(["xdg-open", b.path]))
            if (Config.d.searchRecent) for (const f of RecentFiles.list.filter(f => f.split("/").pop().toLowerCase().includes(l)).slice(0, 4)) add(qsTr("Recent files"), f.split("/").pop(), f.replace(Config.home, "~"), "history", () => Apps.run(["xdg-open", f]))
            for (const f of folders) add(qsTr("Folders"), f.split("/").pop(), f.replace(Config.home, "~"), "folder", () => Apps.run(["thunar", f]))
            for (const f of files.filter(f => !r.some(x => x.cat === qsTr("Recent files") && x.sub === f.replace(Config.home, "~")))) add(qsTr("Files"), f.split("/").pop(), f.replace(Config.home, "~"), "description", () => Apps.run(["xdg-open", f]))
            if (Config.d.searchClipboard && l.length > 1) for (const e of Clip.find(l).filter(e => e.kind === "text").slice(0, 3)) add(qsTr("Clipboard"), e.text.slice(0, 90), qsTr("Press Enter to copy"), "content_paste", () => Clip.copy(e))
            if (/^[\w-]+\.[a-z]{2,}(\/\S*)?$/i.test(t) || /^https?:\/\//.test(t)) add("Web", t, "Open in Firefox", "language", () => Apps.run(["firefox", /^https?:/.test(t) ? t : "https://" + t]))
            add(qsTr("Web"), qsTr("Search the web for “") + t + "”", "Firefox", "language", () => Apps.run(["firefox", "--search", t]))
            return r
        }
        onResultsChanged: sel = 0
        function go(i) { const x = results[i]; if (!x) return; Panels.close(); x.run() }
        // recent and matching files: a bounded look into the home folder, only while typing
        function look(p, kind) { p.running = false; p.environment = { SPUTNIK_HIDDEN: Config.d.searchHidden ? "1" : "0" }; p.command = ["/usr/lib/sputnik/find-files", root.q.trim(), kind, ...Config.d.searchPlaces]; p.running = true }
        Timer { id: lookup; interval: 220; onTriggered: { const go = root.q.trim().length > 1; if (go && Config.d.searchFiles) root.look(find, "f"); else root.files = []; if (go && Config.d.searchFolders) root.look(findDirs, "d"); else root.folders = [] } }
        Process { id: find; stdout: StdioCollector { onStreamFinished: root.files = text.trim() ? text.trim().split("\n").slice(0, 6) : [] } }
        Process { id: findDirs; stdout: StdioCollector { onStreamFinished: root.folders = text.trim() ? text.trim().split("\n").slice(0, 3) : [] } }
        Component.onCompleted: RecentFiles.load()
        Field {
            id: f
            anchors.left: parent.left; anchors.leftMargin: 12; y: 12; width: parent.width - 24; height: 52; size: 18; radius: 16; icon: "search"; hint: qsTr("Search apps, files, settings, or type a sum")
            border.color: "transparent"
            onEdited: t => { root.q = t; lookup.restart() }
            onAccepted: root.go(root.sel)
            Component.onCompleted: input.forceActiveFocus()
            input.Keys.onPressed: e => { if (e.key === Qt.Key_Down) { root.sel = Math.min(root.results.length - 1, root.sel + 1); e.accepted = true } else if (e.key === Qt.Key_Up) { root.sel = Math.max(0, root.sel - 1); e.accepted = true } else if (e.key === Qt.Key_Escape) { Panels.close(); e.accepted = true } lv.positionViewAtIndex(root.sel, ListView.Contain) }
        }
        ListView {
            id: lv
            anchors { fill: parent; topMargin: 70; leftMargin: 12; rightMargin: 12; bottomMargin: 8 }
            model: root.results; clip: true; boundsBehavior: Flickable.StopAtBounds
            delegate: Item {
                required property var modelData
                required property int index
                readonly property bool head: index === 0 || root.results[index - 1]?.cat !== modelData.cat
                width: lv.width; height: 48 + (head ? 24 : 0)
                T { visible: head; anchors.left: parent.left; anchors.leftMargin: 8; y: 4; text: modelData.cat; size: 11; weight: 620; dim: true }
                Rectangle {
                    y: head ? 24 : 0; width: parent.width; height: 46; radius: 12
                    color: root.sel === index ? Theme.alpha(Theme.accent, 0.5) : st.hot ? Theme.hover : "transparent"
                    AppIcon { visible: modelData.app !== ""; anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; size: 30; name: modelData.app }
                    Icon { visible: modelData.app === ""; anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter; size: 22; name: modelData.icon }
                    Column { anchors.left: parent.left; anchors.leftMargin: 54; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 70
                        T { width: parent.width; text: modelData.name; size: 14; weight: 560 } T { width: parent.width; text: modelData.sub; size: 11; dim: true } }
                    Tap { id: st; anchors.fill: parent; onClicked: root.go(index) }
                }
            }
        }
    }
}
