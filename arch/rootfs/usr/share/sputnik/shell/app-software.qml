//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.common
import qs.ui

// Graphical front end to pacman. Everything that changes the system goes through polkit and runs a full, signed transaction.
ShellRoot {
    id: shell
    property string query: ""
    property var results: []
    property var sel: null
    property string log: ""
    property string job: ""
    property int jobCode: -1
    property var installedNames: ({})
    function refreshInstalled() { qn.go(["pacman", "-Qq"]) }
    function open(p) { sel = p; plan = ""; det.go(["sh", "-c", "LC_ALL=C pacman -Si -- \"$1\" 2>/dev/null || LC_ALL=C pacman -Qi -- \"$1\"", "x", p.name]) }
    property string plan: ""
    Run { id: qn; onDone: (o, c) => { const m = {}; for (const n of o.split("\n")) m[n] = 1; shell.installedNames = m } }
    Run { id: det; onDone: (o, c) => { const d = {}; for (const l of o.split("\n")) { const m = /^([A-Z][\w /-]+?)\s*:\s(.*)$/.exec(l); if (m && !d[m[1]]) d[m[1]] = m[2] } if (shell.sel) shell.sel = Object.assign({}, shell.sel, { d: d }) } }
    Run { id: planRun; onDone: (o, c) => shell.plan = o.trim() || planRun.err.trim() }
    Process {
        id: tx
        stdout: SplitParser { onRead: l => shell.log = (shell.log + l + "\n").slice(-9000) }
        stderr: SplitParser { onRead: l => shell.log = (shell.log + l + "\n").slice(-9000) }
        onExited: c => { shell.jobCode = c; shell.refreshInstalled(); if (shell.sel) shell.open(shell.sel); if (shell.selfRunning) { shell.selfRunning = false; own.go() } shell.stepped(c) }
    }
    property bool selfRunning: false
    function updateSelf() { if (tx.running) return; job = qsTr("Updating Sputnik"); log = ""; jobCode = -1; selfRunning = true; tx.command = ["pkexec", "/usr/lib/sputnik/self-update", "apply"]; tx.running = true; win.page = "activity" }
    function run(name, args) { if (tx.running) return; job = name; log = ""; jobCode = -1; tx.command = ["pkexec", "/usr/lib/sputnik/pkg", ...args]; tx.running = true; win.page = "activity" }
    Component.onCompleted: { refreshInstalled(); const p = Quickshell.env("SPUTNIK_PAGE"); if (p && !["store", "updates", "installed", "find", "activity", "aur"].includes(p)) { query = p; win.page = "find" } }

    // ---- the store: one click for each program of assets/store/apps.txt
    property var apps: []
    property var flat: ({})                // installed from Flathub
    property var queue: []                 // waiting; the first one is being worked on
    property string failed: ""
    readonly property var now: queue[0] ?? null
    readonly property string pictures: Config.cacheDir + "/store/"
    property int stamp: 0
    readonly property var cats: [["all", qsTr("All"), "apps"], ["games", qsTr("Games"), "sports_esports"], ["chat", qsTr("Chat"), "chat"], ["web", qsTr("Internet"), "language"], ["media", qsTr("Music and video"), "play_circle"], ["create", qsTr("Create"), "palette"], ["office", qsTr("Office and study"), "description"], ["dev", qsTr("Develop"), "code"], ["tools", qsTr("Tools"), "build"]]
    function has(a) { return a.src === "flathub" ? !!flat[a.pkg] : a.pkg.split(" ").every(p => installedNames[p]) }
    function waiting(a) { return queue.some(q => q.app.pkg === a.pkg) }
    function want(a, what) { if (waiting(a)) return; failed = ""; queue = [...queue, { app: a, what: what }]; step() }
    function step() {
        if (!now || tx.running) return
        const a = now.app, add = now.what === "install"
        job = (add ? qsTr("Installing ") : qsTr("Removing ")) + a.name; log = ""; jobCode = -1
        tx.command = a.src === "flathub" ? ["/usr/lib/sputnik/store", add ? "install" : "remove", a.pkg] : ["pkexec", "/usr/lib/sputnik/pkg", add ? "install" : "remove", ...(add ? a.pkg.split(" ") : [a.pkg.split(" ")[0]])]
        tx.running = true
    }
    function stepped(code) {
        const q = now; if (!q) return
        queue = queue.slice(1)
        if (code !== 0) failed = q.app.pkg
        else if (q.what === "install") { tellDone.app = q.app; tellDone.restart() } else if (q.app.desk) Quickshell.execDetached(["sputnik-ipc", "dock", "remove", q.app.desk])
        refreshFlat(); Qt.callLater(step)
    }
    // the new program goes onto the dock, and a notification offers to open it
    Timer { id: tellDone; property var app; interval: 1500; onTriggered: { if (Config.d.storeDock) Quickshell.execDetached(["sputnik-ipc", "dock", "add", app.desk]); Quickshell.execDetached(["sh", "-c", 'a=$(timeout 60 notify-send -a "$4" -i sputnik-store -A default="$2" -A open="$2" "$1"); [ -n "$a" ] && exec gtk-launch "$3"', "x", qsTr("%1 is installed").arg(app.name), qsTr("Open"), app.desk, qsTr("App Store")]) } }
    function refreshFlat() { fl.go(["/usr/lib/sputnik/store", "list"]) }
    Run { id: fl; onDone: o => { const m = {}; for (const n of o.trim().split("\n")) if (n) m[n] = 1; shell.flat = m } }
    Run { id: pics; auto: true; command: ["/usr/lib/sputnik/store", "icons"]; onDone: shell.stamp++ }
    FileView { path: "/usr/share/sputnik/store/apps.json"; blockLoading: true; onLoaded: { try { shell.apps = JSON.parse(text()).apps } catch (e) { console.warn("apps.json", e) } shell.refreshFlat() } }
    // ---- Sputnik itself
    property var self: ({})
    Run { id: own; auto: true; command: ["/usr/lib/sputnik/self-update", "check"]; onDone: (o, c) => { const v = k => (new RegExp("^" + k + " (.*)$", "m").exec(o) ?? [])[1] ?? ""; shell.self = { have: v("installed"), latest: v("latest"), newer: v("newer") === "yes", size: +v("size"), notes: o.split("\n").filter(l => l.startsWith("note ")).map(l => l.slice(5)), code: c } } }

    AppWindow {
        id: win
        name: qsTr("App Store")
        iconName: "sputnik-store"
        w: 1120; h: 740
        page: ["updates", "installed", "find", "activity", "aur"].includes(Quickshell.env("SPUTNIK_PAGE")) ? Quickshell.env("SPUTNIK_PAGE") : "store"
        pages: [
            { id: "store", name: qsTr("Discover"), icon: "shopping_bag", page: store },
            { id: "find", name: qsTr("All packages"), icon: "search", page: find },
            { id: "installed", name: qsTr("Installed"), icon: "check_circle", page: installed },
            { id: "updates", name: qsTr("Updates"), icon: "update", page: updates },
            { id: "activity", name: qsTr("Activity"), icon: "receipt_long", page: activity },
            { id: "aur", name: qsTr("Community (AUR)"), icon: "groups", page: aur } ]

        component Detail: Card {
            visible: shell.sel !== null
            readonly property var d: shell.sel?.d ?? ({})
            readonly property bool have: !!shell.installedNames[shell.sel?.name ?? ""]
            width: 340
            Scroll { anchors { fill: parent; margins: 20 }
                Column { width: parent.width; spacing: 10
                    T { width: parent.width; text: shell.sel?.name ?? ""; size: 20; weight: 640 }
                    T { width: parent.width; text: d.Description ?? shell.sel?.desc ?? ""; size: 13; dim: true; wrapMode: Text.Wrap; maximumLineCount: 6 }
                    Row { spacing: 8
                        Btn { visible: !have; text: qsTr("Install"); kind: "accent"; size: 38; enabled: !tx.running; onClicked: shell.run(qsTr("Installing ") + shell.sel.name, ["install", shell.sel.name]) }
                        Btn { visible: have; text: qsTr("Remove"); kind: "danger"; size: 38; enabled: !tx.running; onClicked: shell.run(qsTr("Removing ") + shell.sel.name, ["remove", shell.sel.name]) }
                        Btn { text: qsTr("What changes?"); kind: "fill"; size: 38; onClicked: planRun.go(["/usr/lib/sputnik/future-preview", have ? "remove" : "install", shell.sel.name]) } }
                    T { visible: shell.plan !== ""; width: parent.width; text: shell.plan; size: 11; font.family: Theme.mono; wrapMode: Text.WrapAnywhere; elide: Text.ElideNone; maximumLineCount: 40 }
                    Repeater { model: [[qsTr("Version"), "Version"], [qsTr("Repository"), "Repository"], [qsTr("Download"), "Download Size"], [qsTr("On disk"), "Installed Size"], [qsTr("Licence"), "Licenses"], [qsTr("Packager"), "Packager"], [qsTr("Website"), "URL"], [qsTr("Needs"), "Depends On"]]
                        Column { required property var modelData; visible: !!d[modelData[1]]; width: parent.width; T { text: modelData[0]; size: 11; dim: true } T { width: parent.width; text: d[modelData[1]] ?? ""; size: 13; wrapMode: Text.Wrap; maximumLineCount: 6 } } } } } }
        component Results: ListView { id: lv; property string empty: ""; clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle { required property var modelData; readonly property bool on: shell.sel?.name === modelData.name; width: lv.width; height: 60; radius: 13; color: on ? Theme.alpha(Theme.accent, 0.35) : rt.hot ? Theme.hover : Theme.fill
                T { anchors.left: parent.left; anchors.leftMargin: 16; y: 10; width: parent.width - 130; text: modelData.name; size: 14; weight: 580 } T { anchors.left: parent.left; anchors.leftMargin: 16; y: 32; width: parent.width - 130; text: modelData.desc; size: 12; dim: true }
                T { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: shell.installedNames[modelData.name] ? qsTr("Installed") : modelData.repo; size: 12; dim: true } Tap { id: rt; anchors.fill: parent; onClicked: shell.open(modelData) } }
            T { visible: lv.count === 0; anchors.centerIn: parent; text: lv.empty; dim: true } }

        component AppCard: Rectangle {
            id: card
            required property var modelData
            readonly property bool have: shell.has(modelData)
            readonly property bool busy: shell.waiting(modelData)
            readonly property bool active_: shell.now?.app.pkg === modelData.pkg
            height: 92; radius: 16; color: ct.hot ? Theme.hover : Theme.fill; border.width: 1; border.color: shell.failed === modelData.pkg ? Theme.error : Theme.line
            Behavior on color { ColorAnimation { duration: Motion.hover } }
            Tap { id: ct; anchors.fill: parent; cursorShape: Qt.ArrowCursor }
            Rectangle { id: pic; anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter } width: 56; height: 56; radius: 14
                color: img.status === Image.Ready ? "transparent" : Qt.hsva((card.modelData.name.charCodeAt(0) * 37 + card.modelData.name.length * 53) % 360 / 360, 0.5, 0.62, 1)
                T { visible: img.status !== Image.Ready; anchors.centerIn: parent; text: card.modelData.name[0]; size: 24; weight: 700; color: "#ffffff" }
                Image { id: img; anchors.fill: parent; asynchronous: true; mipmap: true; sourceSize: Qt.size(128, 128); fillMode: Image.PreserveAspectFit; source: shell.stamp >= 0 && !pics.running ? "file://" + shell.pictures + card.modelData.icon + ".png" : "" } }
            Column { anchors { left: pic.right; leftMargin: 14; right: act.left; rightMargin: 10; verticalCenter: parent.verticalCenter } spacing: 2
                T { width: parent.width; text: card.modelData.name; size: 14; weight: 620 }
                T { width: parent.width; text: shell.failed === card.modelData.pkg ? qsTr("That did not work. See Activity.") : Lang.code === "ar" ? card.modelData.ar : card.modelData.en; size: 12; dim: true; color: shell.failed === card.modelData.pkg ? Theme.error : Theme.text2; wrapMode: Text.Wrap; maximumLineCount: 2 } }
            Row { id: act; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 2
                Btn { visible: !card.have && !card.busy; text: qsTr("Install"); kind: "accent"; size: 34; onClicked: shell.want(card.modelData, "install") }
                Btn { visible: card.have && !card.busy; text: qsTr("Open"); kind: "fill"; size: 34; onClicked: { const e = Apps.byId(card.modelData.desk); if (e) Apps.launch(e); else Apps.run(["gtk-launch", card.modelData.desk]) } }
                Btn { visible: card.have && !card.busy; icon: "delete"; size: 34; tint: Theme.text2; onClicked: shell.want(card.modelData, "remove") }
                Row { visible: card.busy; spacing: 6; Icon { visible: card.active_; name: "sync"; size: 18; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter; RotationAnimation on rotation { running: card.active_ && win.visible; from: 0; to: 360; duration: 1400; loops: Animation.Infinite } }
                    T { text: !card.active_ ? qsTr("Waiting") : shell.now?.what === "remove" ? qsTr("Removing…") : qsTr("Installing…"); size: 12; dim: true; anchors.verticalCenter: parent.verticalCenter } } }
        }
        Component { id: store; Item {
            id: st
            property string cat: "all"
            property string q: ""
            readonly property var list: shell.apps.filter(a => (cat === "all" || a.cat === cat) && (!q || (a.name + " " + a.en + " " + a.ar).toLowerCase().includes(q)))
            Field { id: sf; anchors { left: parent.left; leftMargin: 20; right: dk.left; rightMargin: 16 } height: 42; icon: "search"; hint: qsTr("What are you looking for?"); onEdited: t => st.q = t.trim().toLowerCase(); Component.onCompleted: input.forceActiveFocus() }
            Row { id: dk; anchors { right: parent.right; rightMargin: 20; verticalCenter: sf.verticalCenter } spacing: 10; T { text: qsTr("Put new apps on the dock"); size: 12; dim: true; anchors.verticalCenter: parent.verticalCenter } Toggle { on: Config.d.storeDock; onToggled: v => Config.d.storeDock = v } }
            Flow { id: cf; anchors { left: parent.left; right: parent.right; top: sf.bottom; margins: 20; topMargin: 12 } spacing: 6
                Repeater { model: shell.cats; Btn { required property var modelData; size: 32; kind: "fill"; icon: modelData[2]; text: modelData[1]; checked: st.cat === modelData[0]; onClicked: st.cat = modelData[0] } } }
            GridView { id: gv; anchors { left: parent.left; right: parent.right; top: cf.bottom; bottom: parent.bottom; leftMargin: 20; rightMargin: 10; topMargin: 14; bottomMargin: 10 } clip: true; boundsBehavior: Flickable.StopAtBounds
                readonly property int n: Math.max(1, Math.floor(width / 330)); cellWidth: Math.floor(width / n); cellHeight: 102
                model: ScriptModel { values: st.list; objectProp: "pkg" }
                delegate: Item { id: cell; required property var modelData; width: gv.cellWidth; height: gv.cellHeight; AppCard { width: parent.width - 10; modelData: cell.modelData } }
                T { visible: gv.count === 0; anchors.centerIn: parent; text: qsTr("Not in the store. Try All packages."); dim: true } }
        } }
        Component { id: find; Item {
            id: fi
            property string state_: qsTr("Search the official Arch repositories")
            Run { id: se; onDone: (o, c) => { const r = []; const ls = o.split("\n"); for (let i = 0; i < ls.length - 1; i += 2) { const m = /^(\S+)\/(\S+) (\S+)/.exec(ls[i]); if (m) r.push({ repo: m[1], name: m[2], ver: m[3], desc: (ls[i + 1] || "").trim() }) } const q = shell.query.toLowerCase(); r.sort((a, b) => (b.name === q) - (a.name === q) || b.name.startsWith(q) - a.name.startsWith(q) || a.name.length - b.name.length); shell.results = r.slice(0, 150); fi.state_ = r.length ? "" : se.err.includes("database") ? qsTr("Load the software list first") : qsTr("Nothing found") } }
            function go() { if (shell.query.trim()) { fi.state_ = qsTr("Searching…"); shell.results = []; se.go(["pacman", "-Ss", "--color", "never", "--", ...shell.query.trim().split(/\s+/)]) } }
            Component.onCompleted: Qt.callLater(go)
            Field { id: f; anchors.left: parent.left; anchors.leftMargin: 20; width: parent.width - 200; height: 42; icon: "search"; hint: qsTr("Name or description"); text: shell.query; onAccepted: t => { shell.query = t; fi.go() } Component.onCompleted: input.forceActiveFocus() }
            Btn { anchors { right: parent.right; rightMargin: 20 } size: 42; text: qsTr("Load list"); icon: "sync"; kind: "fill"; enabled: !tx.running; onClicked: shell.run(qsTr("Loading the software list"), ["refresh"]) }
            Results { anchors { left: parent.left; right: dt.visible ? dt.left : parent.right; top: f.bottom; bottom: parent.bottom; margins: 20; topMargin: 14; rightMargin: 14 } model: shell.results; empty: fi.state_ }
            Detail { id: dt; anchors { right: parent.right; top: f.bottom; bottom: parent.bottom; margins: 20; topMargin: 14 } }
        } }
        Component { id: installed; Item {
            id: ins
            property var all: []
            property string q: ""
            property bool explicit_: true
            onExplicit_Changed: li.go(["sh", "-c", "LC_ALL=C expac -Q '%n\\t%v\\t%d' " + "2>/dev/null || pacman -Q" + (explicit_ ? "e" : "") + " | sed 's/ /\\t/'"])
            Component.onCompleted: li.go(["sh", "-c", "pacman -Qe | sed 's/ /\\t/'"])
            Run { id: li; onDone: (o, c) => ins.all = o.trim().split("\n").map(l => { const p = l.split("\t"); return { name: p[0], ver: p[1], desc: p[1], repo: "" } }) }
            Field { id: f2; anchors.left: parent.left; anchors.leftMargin: 20; width: parent.width - 260; height: 42; icon: "search"; hint: qsTr("Filter"); onEdited: t => ins.q = t.toLowerCase() }
            Btn { anchors { right: parent.right; rightMargin: 20 } size: 42; text: ins.explicit_ ? qsTr("Show everything") : qsTr("Only chosen ones"); kind: "fill"; onClicked: { ins.explicit_ = !ins.explicit_; li.go(["sh", "-c", "pacman -Q" + (ins.explicit_ ? "e" : "") + " | sed 's/ /\\t/'"]) } }
            Results { anchors { left: parent.left; right: d2.visible ? d2.left : parent.right; top: f2.bottom; bottom: parent.bottom; margins: 20; topMargin: 14; rightMargin: 14 } model: ins.all.filter(p => !ins.q || p.name.includes(ins.q)); empty: qsTr("Nothing here") }
            Detail { id: d2; anchors { right: parent.right; top: f2.bottom; bottom: parent.bottom; margins: 20; topMargin: 14 } }
        } }
        Component { id: updates; PageScroll {
            id: up
            property var list: []
            property string msg: qsTr("Checking…")
            Run { id: chk; auto: true; command: ["checkupdates", "--nocolor"]; onDone: (o, c) => { up.list = o.trim() ? o.trim().split("\n") : []; up.msg = c === 0 ? up.list.length + qsTr(" updates available") : c === 2 ? qsTr("Everything is up to date") : qsTr("Could not reach the package servers") } }
            Group { title: "Sputnik OS " + (shell.self.have ?? ""); note: own.running ? qsTr("Checking…") : shell.self.newer ? qsTr("Version %1 is ready").arg(shell.self.latest) : shell.self.latest ? qsTr("This is the newest version") : qsTr("GitHub could not be reached")
                Repeater { model: shell.self.newer ? shell.self.notes : []; T { required property string modelData; width: parent.width; text: "•  " + modelData; size: 13; wrapMode: Text.Wrap; maximumLineCount: 3; bottomPadding: 3 } }
                Rowi { visible: !!shell.self.newer; label: qsTr("Your files and settings stay"); note: qsTr("%1 MB. A restore point is made first.").arg(Math.round((shell.self.size ?? 0) / 1048576)); Btn { text: qsTr("Update Sputnik"); kind: "accent"; enabled: !tx.running; onClicked: shell.updateSelf() } }
                Rowi { label: qsTr("Tell me about new versions"); note: qsTr("Asks GitHub once a day; nothing about this computer is sent"); Btn { icon: "sync"; size: 34; enabled: !own.running; anchors.verticalCenter: parent.verticalCenter; onClicked: own.go() } Toggle { anchors.verticalCenter: parent.verticalCenter; on: Config.d.updateCheck; onToggled: v => Config.d.updateCheck = v } } }
            Group { title: up.msg; note: qsTr("Always the whole system, as Arch requires")
                Rowi { label: qsTr("Read arch news before large updates"); note: "archlinux.org"; Btn { text: qsTr("Arch news"); kind: "fill"; onClicked: Apps.run(["firefox", "https://archlinux.org/news/"]) } Btn { text: qsTr("Check again"); kind: "fill"; onClicked: { up.msg = qsTr("Checking…"); chk.go() } } Btn { text: qsTr("Update everything"); kind: "accent"; enabled: up.list.length > 0 && !tx.running; onClicked: shell.run(qsTr("Updating the system"), ["update"]) } }
                Repeater { model: up.list; Rowi { required property string modelData; readonly property var p: modelData.split(" "); height: 32; label: p[0]; T { text: p[1] + "  →  " + (p[3] ?? ""); size: 12; dim: true; font.family: Theme.mono } } } }
        } }
        Component { id: activity; Item {
            Card { anchors { fill: parent; margins: 20; topMargin: 0 }
                Icon { anchors.left: parent.left; anchors.leftMargin: 20; y: 18; size: 24; name: tx.running ? "sync" : shell.jobCode === 0 ? "check_circle" : shell.jobCode > 0 ? "error" : "receipt_long"; color: tx.running ? Theme.accent : shell.jobCode === 0 ? Theme.success : shell.jobCode > 0 ? Theme.error : Theme.text2; RotationAnimation on rotation { running: tx.running; onStopped: parent.rotation = 0; from: 0; to: 360; duration: 1400; loops: Animation.Infinite } }
                T { anchors.left: parent.left; anchors.leftMargin: 56; y: 18; height: 24; text: shell.job ? shell.job + (tx.running ? "…" : shell.jobCode === 0 ? " — done" : shell.jobCode === 126 || shell.jobCode === 127 ? " — not allowed" : " — failed") : qsTr("Nothing has run yet"); size: 15; weight: 600 }
                Flickable { id: fl; anchors { fill: parent; margins: 20; topMargin: 58 } clip: true; contentHeight: lg.implicitHeight; onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
                    T { id: lg; width: fl.width; text: shell.log; size: 12; font.family: Theme.mono; wrapMode: Text.WrapAnywhere; elide: Text.ElideNone; lineHeight: 1.2 } } }
        } }
        Component { id: aur; PageScroll {
            Group { title: qsTr("Arch User Repository")
                T { width: parent.width; text: "The AUR holds build scripts written by other users. Nobody at Arch or Sputnik checks them, and a bad one can damage your system or steal data. Sputnik does not install from it for you.\n\nIf you want a program from the AUR, read its PKGBUILD first, then build it yourself with makepkg."; size: 13; wrapMode: Text.Wrap; elide: Text.ElideNone; maximumLineCount: 12; bottomPadding: 10 }
                Rowi { label: qsTr("Browse the AUR"); Btn { text: qsTr("Open in Firefox"); kind: "fill"; onClicked: Apps.run(["firefox", "https://aur.archlinux.org/"]) } } }
        } }
    }
}
