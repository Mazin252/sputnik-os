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
        onExited: c => { shell.jobCode = c; shell.refreshInstalled(); if (shell.sel) shell.open(shell.sel); if (shell.selfRunning) { shell.selfRunning = false; own.go(); shell.updated() } shell.stepped(c) }
    }
    property bool selfRunning: false
    property string wish: { const p = Quickshell.env("SPUTNIK_PAGE") ?? ""; return ["", "store", "updates", "installed", "find", "activity", "aur"].includes(p) ? "" : p }
    // everything in one go: the Arch packages, Sputnik itself, the programs from Flathub
    signal updated()
    function updateAll(system, self, flat) { if (tx.running) return; job = qsTr("Updating everything"); log = ""; jobCode = -1; selfRunning = true; tx.command = ["/usr/lib/sputnik/update-all", system ? "1" : "0", self ? "1" : "0", flat ? "1" : "0"]; tx.running = true; win.page = "activity" }
    function run(name, args) { if (tx.running) return; job = name; log = ""; jobCode = -1; tx.command = ["pkexec", "/usr/lib/sputnik/pkg", ...args]; tx.running = true; win.page = "activity" }
    Component.onCompleted: refreshInstalled()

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
    Run { id: own; auto: true; command: ["/usr/lib/sputnik/self-update", "check"]; onDone: (o, c) => { const v = k => (new RegExp("^" + k + " (.*)$", "m").exec(o) ?? [])[1] ?? ""; shell.self = { have: v("installed"), latest: v("latest"), newer: v("newer") === "yes", unsigned: v("unsigned") === "yes", size: +v("size"), notes: o.split("\n").filter(l => l.startsWith("note ")).map(l => l.slice(5)), code: c } } }

    AppWindow {
        id: win
        name: qsTr("App Store")
        iconName: "sputnik-store"
        w: 1120; h: 740
        page: ["updates", "installed", "find", "activity", "aur"].includes(Quickshell.env("SPUTNIK_PAGE")) ? Quickshell.env("SPUTNIK_PAGE") : "store"
        onPageChanged: if (!pages.some(p => p.id === page)) { shell.wish = page; page = "store" }      // sputnik-app software WORDS: a search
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
            signal chosen()
            Tap { id: ct; anchors.fill: parent; onClicked: card.chosen() }
            Rectangle { id: pic; anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter } width: 56; height: 56; radius: 14
                color: img.status === Image.Ready ? "transparent" : Qt.hsva((card.modelData.name.charCodeAt(0) * 37 + card.modelData.name.length * 53) % 360 / 360, 0.5, 0.62, 1)
                T { visible: img.status !== Image.Ready; anchors.centerIn: parent; text: card.modelData.name[0]; size: 24; weight: 700; color: "#ffffff" }
                Image { id: img; anchors.fill: parent; asynchronous: true; mipmap: true; sourceSize: Qt.size(128, 128); fillMode: Image.PreserveAspectFit; source: card.modelData.pic ? card.modelData.pic : shell.stamp >= 0 && !pics.running ? "file://" + shell.pictures + card.modelData.icon + ".png" : "" } }
            Column { anchors { left: pic.right; leftMargin: 14; right: act.left; rightMargin: 10; verticalCenter: parent.verticalCenter } spacing: 2
                Row { width: parent.width; spacing: 5; T { width: Math.min(implicitWidth, parent.width - (vb.visible ? 22 : 0)); text: card.modelData.name; size: 14; weight: 620 } Icon { id: vb; visible: !!card.modelData.verified; name: "verified"; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter } }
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
            property var view: null                 // the program whose page is open
            property var more: []                   // from all of Flathub
            property string asked: ""
            readonly property var own: shell.apps.filter(a => (cat === "all" || a.cat === cat || q) && (!q || (a.name + " " + a.en + " " + a.ar).toLowerCase().includes(q)))
            readonly property var list: q ? [...own, ...more.filter(m => !shell.apps.some(a => a.pkg === m.pkg || a.icon === m.pkg))] : own
            onQChanged: { more = []; if (q.length > 1) ask.restart(); else ask.stop() }
            Timer { id: ask; interval: 550; onTriggered: { if (fs.running) { restart(); return } st.asked = st.q; fs.go(["/usr/lib/sputnik/store", "search", JSON.stringify({ query: st.q, hits_per_page: 40 })]) } }
            Run { id: fs; onDone: (o, c) => { if (st.asked !== st.q) return; try { st.more = JSON.parse(o).hits.filter(h => h.type === "desktop-application" || h.type === "desktop").map(h => ({ name: h.name, cat: "", src: "flathub", pkg: h.app_id, desk: h.app_id, icon: h.app_id, en: h.summary, ar: h.summary, pic: h.icon ?? "", verified: h.verification_verified === true, maker: h.developer_name ?? "" })) } catch (e) { st.more = [] } } }
            Item { anchors.fill: parent; visible: !st.view
                Field { id: sf; anchors { left: parent.left; leftMargin: 20; right: dk.left; rightMargin: 16 } height: 42; icon: "search"; hint: qsTr("Search all apps, more than 3000 from Flathub"); onEdited: t => st.q = t.trim().toLowerCase(); function look() { if (!shell.wish) return; text = shell.wish; st.view = null; st.q = shell.wish.toLowerCase(); shell.wish = "" }
                    Component.onCompleted: { look(); input.forceActiveFocus() } Connections { target: shell; function onWishChanged() { Qt.callLater(sf.look) } } }
                Row { id: dk; anchors { right: parent.right; rightMargin: 20; verticalCenter: sf.verticalCenter } spacing: 10; T { text: qsTr("Put new apps on the dock"); size: 12; dim: true; anchors.verticalCenter: parent.verticalCenter } Toggle { on: Config.d.storeDock; onToggled: v => Config.d.storeDock = v } }
                Flow { id: cf; visible: !st.q; height: visible ? implicitHeight : 0; anchors { left: parent.left; right: parent.right; top: sf.bottom; margins: 20; topMargin: 12 } spacing: 6
                    Repeater { model: shell.cats; Btn { required property var modelData; size: 32; kind: "fill"; icon: modelData[2]; text: modelData[1]; checked: st.cat === modelData[0]; onClicked: st.cat = modelData[0] } } }
                T { id: tell_; visible: st.q !== ""; anchors { left: parent.left; leftMargin: 22; top: sf.bottom; topMargin: 12 } text: fs.running || ask.running ? qsTr("Searching Flathub…") : st.list.length ? qsTr("The check mark: Flathub confirmed that the app comes from its own makers") : ""; size: 12; dim: true }
                GridView { id: gv; anchors { left: parent.left; right: parent.right; top: st.q ? tell_.bottom : cf.bottom; bottom: parent.bottom; leftMargin: 20; rightMargin: 10; topMargin: 14; bottomMargin: 10 } clip: true; boundsBehavior: Flickable.StopAtBounds
                    readonly property int n: Math.max(1, Math.floor(width / 330)); cellWidth: Math.floor(width / n); cellHeight: 102
                    model: ScriptModel { values: st.list; objectProp: "pkg" }
                    delegate: Item { id: cell; required property var modelData; width: gv.cellWidth; height: gv.cellHeight; AppCard { width: parent.width - 10; modelData: cell.modelData; onChosen: st.view = cell.modelData } }
                    T { visible: gv.count === 0 && !fs.running && !ask.running; anchors.centerIn: parent; text: qsTr("Nothing found. Try All packages."); dim: true } }
            }
            Loader { anchors.fill: parent; active: st.view !== null; sourceComponent: About { app: st.view; onBack: st.view = null } }
        } }
        // ---- the page of one program: pictures, size, what it may use
        component About: Item {
            id: ab
            required property var app
            signal back()
            property var info: ({})
            property var size_: ({})
            property bool ok_: !!app.verified
            property string size2: ""
            readonly property bool have: shell.has(app)
            readonly property bool busy: shell.waiting(app)
            readonly property bool flat: app.src === "flathub"
            Run { id: dt_; auto: ab.app.icon !== "-"; command: ["/usr/lib/sputnik/store", "details", ab.app.icon]; onDone: o => { const l = o.split("\n"), j = s => { try { return JSON.parse(s) ?? {} } catch (e) { return {} } }; ab.info = j(l[0]); ab.size_ = j(l[1]); if (ab.flat) ab.ok_ = j(l[2]).verified === true } }
            Run { auto: !ab.flat; command: ["sh", "-c", 'LC_ALL=C pacman -Si -- "$1" 2>/dev/null | sed -n "s/^Download Size *: //p; s/^Installed Size *: //p" | tr "\n" "|"', "x", ab.app.pkg.split(" ")[0]]; onDone: o => ab.size2 = o }
            function mb(b) { return b > 1e9 ? (b / 1e9).toFixed(1) + qsTr(" GB") : Math.max(1, Math.round(b / 1e6)) + qsTr(" MB") }
            readonly property string down: flat ? (size_.download_size ? mb(size_.download_size) : "") : (size2.split("|")[0] ?? "").replace("MiB", "MB").replace("GiB", "GB").replace("KiB", "KB")
            readonly property string disk: flat ? (size_.installed_size ? mb(size_.installed_size) : "") : (size2.split("|")[1] ?? "").replace("MiB", "MB").replace("GiB", "GB").replace("KiB", "KB")
            readonly property var shots: (info.screenshots ?? []).map(s => { const z = (s.sizes ?? []).filter(x => x.src).sort((a, b) => a.width - b.width); return (z.find(x => +x.width >= 700) ?? z[z.length - 1])?.src ?? "" }).filter(x => x)
            readonly property var may: {
                const p = size_.metadata?.permissions; if (!flat || !p) return []
                const has = (k, v) => (p[k] ?? []).includes(v), fs = (p.filesystems ?? []).map(f => f.split(":")[0]), l = []
                if (has("shared", "network")) l.push(["language", qsTr("The internet")])
                if (fs.includes("host") || fs.includes("home") || fs.includes("~")) l.push(["folder", qsTr("All your files")]); else if (fs.some(f => f.startsWith("xdg-") && !/^xdg-(run|config|data|cache)/.test(f))) l.push(["folder", qsTr("Some of your folders")]); else l.push(["folder_off", qsTr("Only files you choose")])
                if (has("sockets", "pulseaudio")) l.push(["mic", qsTr("Sound and microphone")])
                if (has("devices", "all")) l.push(["photo_camera", qsTr("Camera and other devices")])
                return l
            }
            function plain(h) { return (h ?? "").replace(/<li>\s*/g, "•  ").replace(/<\/(p|li|ul|ol)>/g, "\n").replace(/<[^>]*>/g, "").replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/[ \t]*\n[ \t]*/g, "\n").replace(/\n{2,}/g, "\n").trim() }
            PageScroll {
                Btn { icon: "arrow_back"; text: qsTr("Back"); kind: "fill"; size: 34; onClicked: ab.back() }
                Card { width: parent.width; height: 118
                    Image { id: pi; anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter } width: 78; height: 78; asynchronous: true; mipmap: true; sourceSize: Qt.size(128, 128); fillMode: Image.PreserveAspectFit; source: ab.app.pic || (ab.app.icon !== "-" ? "file://" + shell.pictures + ab.app.icon + ".png" : "") }
                    Column { anchors { left: pi.right; leftMargin: 18; right: ba.left; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 3
                        Row { width: parent.width; spacing: 7; T { width: Math.min(implicitWidth, parent.width - 30); text: ab.app.name; size: 21; weight: 650 } Icon { visible: ab.ok_; name: "verified"; size: 20; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter } }
                        T { width: parent.width; text: Lang.code === "ar" ? ab.app.ar : ab.app.en; size: 13; dim: true; wrapMode: Text.Wrap; maximumLineCount: 2 }
                        T { width: parent.width; text: [ab.info.developer_name ?? "", ab.flat ? ab.ok_ ? qsTr("Checked by Flathub") : qsTr("Packaged by volunteers, not by its makers") : qsTr("From the official Arch repositories")].filter(x => x).join("  ·  "); size: 12; dim: true } }
                    Row { id: ba; anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } spacing: 6
                        Btn { visible: !ab.have && !ab.busy; text: qsTr("Install"); kind: "accent"; size: 40; onClicked: shell.want(ab.app, "install") }
                        Btn { visible: ab.have && !ab.busy; text: qsTr("Open"); kind: "accent"; size: 40; onClicked: { const e = Apps.byId(ab.app.desk); if (e) Apps.launch(e); else Apps.run(["gtk-launch", ab.app.desk]) } }
                        Btn { visible: ab.have && !ab.busy; icon: "delete"; kind: "fill"; size: 40; onClicked: shell.want(ab.app, "remove") }
                        T { visible: ab.busy; text: shell.now?.app.pkg !== ab.app.pkg ? qsTr("Waiting") : shell.now?.what === "remove" ? qsTr("Removing…") : qsTr("Installing…"); size: 13; dim: true; anchors.verticalCenter: parent.verticalCenter } } }
                T { visible: shell.failed === ab.app.pkg; text: qsTr("That did not work. See Activity."); size: 13; color: Theme.error }
                ListView { visible: count > 0; width: parent.width; height: 250; orientation: ListView.Horizontal; spacing: 12; clip: true; boundsBehavior: Flickable.StopAtBounds; model: ab.shots
                    delegate: Rectangle { required property string modelData; width: Math.max(160, sh_.status === Image.Ready ? 250 * sh_.implicitWidth / sh_.implicitHeight : 400); height: 250; radius: 14; color: Theme.fill; clip: true; Image { id: sh_; anchors.fill: parent; asynchronous: true; source: modelData; sourceSize.height: 500; fillMode: Image.PreserveAspectFit; mipmap: true } } }
                Row { spacing: 10; Repeater { model: [["download", qsTr("Download"), ab.down], ["hard_drive", qsTr("On disk"), ab.disk], ["gavel", qsTr("Licence"), String(ab.info.project_license ?? "").replace(/^LicenseRef-proprietary.*/, qsTr("Not open source"))], ["update", qsTr("Version"), ab.info.releases?.[0]?.version ?? ""]]
                    Rectangle { required property var modelData; visible: modelData[2] !== ""; width: Math.max(130, Math.min(240, vr.implicitWidth + 58)); height: 58; radius: 14; color: Theme.fill
                        Icon { anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter } name: modelData[0]; size: 20; color: Theme.text2 }
                        Column { anchors { left: parent.left; leftMargin: 44; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } T { text: modelData[1]; size: 11; dim: true } T { id: vr; width: Math.min(implicitWidth, 180); text: modelData[2]; size: 14; weight: 600 } } } } }
                Group { visible: ab.may.length > 0 || !ab.flat; title: qsTr("What it may use"); note: ab.flat ? qsTr("Change it later in Control Center, Privacy") : ""
                    Flow { visible: ab.flat; width: parent.width; spacing: 8; bottomPadding: 8; Repeater { model: ab.may; Rectangle { required property var modelData; width: mr.implicitWidth + 24; height: 34; radius: 17; color: Theme.fill; border.width: 1; border.color: Theme.line; Row { id: mr; anchors.centerIn: parent; spacing: 7; Icon { name: modelData[0]; size: 17; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter } T { text: modelData[1]; size: 13; anchors.verticalCenter: parent.verticalCenter } } } } }
                    T { visible: !ab.flat; width: parent.width; text: qsTr("Everything you can use yourself, like every program from Arch"); size: 13; dim: true; bottomPadding: 6 } }
                Group { visible: !!ab.info.description; title: qsTr("About it"); T { width: parent.width; text: ab.plain(ab.info.description); size: 13; wrapMode: Text.Wrap; maximumLineCount: 60; lineHeight: 1.2; bottomPadding: 8 } }
                T { visible: dt_.running; text: qsTr("Loading pictures and details…"); size: 12; dim: true }
            }
        }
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
            property var flats: []
            property bool failed_: false
            readonly property bool looking: chk.running || fchk.running || own.running
            readonly property bool self_: !!shell.self.newer && !shell.self.unsigned
            readonly property int total: list.length + flats.length + (self_ ? 1 : 0)
            function look() { chk.running = true; fchk.running = true; own.running = true }
            Connections { target: shell; function onUpdated() { up.look() } }
            Run { id: chk; auto: true; command: ["checkupdates", "--nocolor"]; onDone: (o, c) => { up.list = o.trim() ? o.trim().split("\n") : []; up.failed_ = c === 1 } }
            Run { id: fchk; auto: true; command: ["/usr/lib/sputnik/store", "updates"]; onDone: o => up.flats = o.trim() ? o.trim().split("\n").map(l => l.split("\t")) : [] }
            Card { width: parent.width; height: 96
                Icon { id: ui; anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter } name: up.looking ? "sync" : up.total ? "update" : up.failed_ ? "cloud_off" : "check_circle"; size: 34; color: up.total || up.looking ? Theme.accent : up.failed_ ? Theme.warning : Theme.success }
                Column { anchors { left: ui.right; leftMargin: 18; right: ub.left; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 3
                    T { width: parent.width; text: tx.running ? shell.job + "…" : up.looking ? qsTr("Checking…") : up.total ? qsTr("%1 updates are ready").arg(up.total) : up.failed_ ? qsTr("Could not reach the package servers") : qsTr("Everything is up to date"); size: 18; weight: 640 }
                    T { width: parent.width; text: qsTr("The system, Sputnik and the apps from Flathub together. A restore point is made first."); size: 12; dim: true } }
                Row { id: ub; anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } spacing: 8
                    Btn { icon: "sync"; kind: "fill"; size: 42; enabled: !up.looking && !tx.running; onClicked: up.look() }
                    Btn { visible: up.total > 0; text: qsTr("Update everything"); kind: "accent"; size: 42; enabled: !tx.running && !up.looking; onClicked: shell.updateAll(up.list.length > 0 || up.self_, up.self_, up.flats.length > 0) } } }
            Group { title: "Sputnik OS " + (shell.self.have ?? ""); note: own.running ? qsTr("Checking…") : shell.self.newer ? qsTr("Version %1 is ready").arg(shell.self.latest) : shell.self.latest ? qsTr("This is the newest version") : shell.self.unsigned ? "" : qsTr("GitHub could not be reached")
                Repeater { model: shell.self.newer ? shell.self.notes : []; T { required property string modelData; width: parent.width; text: "•  " + modelData; size: 13; wrapMode: Text.Wrap; maximumLineCount: 3; bottomPadding: 3 } }
                T { visible: !!shell.self.unsigned; width: parent.width; text: qsTr("The release on GitHub does not carry the signature of Sputnik, so it is not used. Nothing was changed."); size: 13; color: Theme.warning; wrapMode: Text.Wrap; bottomPadding: 6 }
                Rowi { visible: up.self_; label: qsTr("Your files and settings stay"); note: qsTr("%1 MB. Signed by Sputnik, checked before installing").arg(Math.round((shell.self.size ?? 0) / 1048576)) }
                Rowi { label: qsTr("Tell me about new versions"); note: qsTr("Asks GitHub once a day; nothing about this computer is sent"); Toggle { on: Config.d.updateCheck; onToggled: v => Config.d.updateCheck = v } } }
            Group { visible: up.flats.length > 0; title: qsTr("Apps from Flathub")
                Repeater { model: up.flats; Rowi { required property var modelData; height: 34; label: modelData[1] || modelData[0]; T { text: (modelData[2] ?? "") + "   " + (modelData[3] ?? ""); size: 12; dim: true; font.family: Theme.mono } } } }
            Group { title: qsTr("System"); note: up.list.length ? qsTr("Always the whole system, as Arch requires") : ""
                Rowi { label: qsTr("Go back to an earlier version"); note: qsTr("If an update breaks something: restart and choose “Earlier versions” in the start menu"); Btn { text: qsTr("Restore points"); kind: "fill"; onClicked: Actions.app("mission", "recovery") } }
                Rowi { label: qsTr("Read arch news before large updates"); note: "archlinux.org"; Btn { text: qsTr("Arch news"); kind: "fill"; onClicked: Apps.run(["xdg-open", "https://archlinux.org/news/"]) } }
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
