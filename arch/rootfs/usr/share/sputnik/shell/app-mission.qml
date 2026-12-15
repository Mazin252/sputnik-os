//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.common
import qs.ui

ShellRoot {
    id: shell
    property var info: ({})
    Component.onCompleted: Sys.users++
    Run { auto: true; command: ["/usr/lib/sputnik/sysinfo"]; onDone: (o, c) => { const r = {}; for (const l of o.trim().split("\n")) { const i = l.indexOf("="); if (i > 0) r[l.slice(0, i)] = l.slice(i + 1) } shell.info = r } }

    AppWindow {
        id: win
        name: qsTr("Mission Control")
        iconName: "sputnik-mission"
        w: 1080; h: 720
        pages: [
            { id: "overview", name: qsTr("Overview"), icon: "dashboard", page: overview },
            { id: "performance", name: qsTr("Performance"), icon: "speed", page: performance },
            { id: "apps", name: qsTr("Processes"), icon: "apps", page: procs },
            { id: "inspector", name: qsTr("Resource Inspector"), icon: "search", page: inspector },
            { id: "storage", name: qsTr("Storage"), icon: "hard_drive", page: storage },
            { id: "network", name: qsTr("Network"), icon: "lan", page: network },
            { id: "downloads", name: qsTr("Downloads"), icon: "download", page: downloads },
            { id: "workspaces", name: qsTr("Workspaces"), icon: "workspaces", page: workspaces },
            { id: "appearance", name: qsTr("Appearance"), icon: "palette", page: appearance },
            { id: "updates", name: qsTr("Updates"), icon: "update", page: updates, group: qsTr("Care") },
            { id: "preview", name: qsTr("Future Preview"), icon: "visibility", page: preview },
            { id: "security", name: qsTr("Security"), icon: "shield", page: security },
            { id: "recovery", name: qsTr("Time Machine"), icon: "history", page: recovery },
            { id: "recorder", name: qsTr("Flight Recorder"), icon: "receipt_long", page: recorder },
            { id: "developer", name: qsTr("Developer tools"), icon: "code", page: developer },
            { id: "about", name: qsTr("About this system"), icon: "info", page: about } ]

        component Big: Card { property string icon; property string label; property string value; property string note; property real meter: -1; width: (parent.width - 24) / 3; height: 118
            Icon { anchors.left: parent.left; anchors.leftMargin: 18; y: 18; name: icon; size: 22; color: Theme.accent } T { anchors.left: parent.left; anchors.leftMargin: 50; y: 18; text: label; size: 13; dim: true; height: 22 }
            T { anchors.left: parent.left; anchors.leftMargin: 18; y: 46; width: parent.width - 36; text: value; size: 23; weight: 640 } T { anchors.left: parent.left; anchors.leftMargin: 18; y: 76; width: parent.width - 36; text: note; size: 12; dim: true }
            Meter { visible: parent.meter >= 0; anchors.left: parent.left; anchors.leftMargin: 18; y: 102; width: parent.width - 36; height: 5; value: parent.meter } }

        Component { id: overview; PageScroll {
            Row { width: parent.width; spacing: 12
                Big { icon: "memory"; label: qsTr("Processor"); value: Math.round(Sys.cpu * 100) + " %"; note: (shell.info.cpu ?? "").slice(0, 40); meter: Sys.cpu }
                Big { icon: "memory_alt"; label: qsTr("Memory"); value: (Sys.memUsed / 1048576).toFixed(2) + qsTr(" GB"); note: qsTr("of ") + (Sys.memTotal / 1048576).toFixed(1) + qsTr(" GB · ") + (Sys.memAvail / 1048576).toFixed(1) + qsTr(" GB available"); meter: Sys.mem }
                Big { icon: "hard_drive"; label: qsTr("System storage"); value: Sys.rootDisk ? Sys.bytes(Sys.rootDisk.avail) + qsTr(" free") : "–"; note: Sys.rootDisk ? qsTr("of ") + Sys.bytes(Sys.rootDisk.size) : ""; meter: Sys.rootDisk ? Sys.rootDisk.used / Sys.rootDisk.size : 0 } }
            Row { width: parent.width; spacing: 12
                Big { icon: Net.icon; label: qsTr("Network"); value: Net.online ? Net.label : qsTr("Offline"); note: "↓ " + Sys.bytes(Sys.down) + "/s   ↑ " + Sys.bytes(Sys.up) + "/s" }
                Big { icon: "schedule"; label: qsTr("Running for"); value: Sys.uptime; note: qsTr("Load ") + Sys.load.toFixed(2) }
                Big { icon: "blur_on"; label: qsTr("Desktop"); value: Perf.names[Perf.profile]; note: Perf.renderer.split(";")[0] } }
            Group { title: qsTr("System")
                Repeater { model: [[qsTr("Edition"), "os"], [qsTr("Kernel"), "kernel"], [qsTr("Window manager"), "hyprland"], [qsTr("Shell"), "quickshell"], [qsTr("Graphics"), "gpu"]]; Rowi { required property var modelData; label: modelData[0]; height: 34; T { text: shell.info[modelData[1]] || "–"; size: 13; dim: true; width: Math.min(implicitWidth, 460) } } } }
        } }
        Component { id: performance; PageScroll {
            Group { title: qsTr("Processor"); note: Math.round(Sys.cpu * 100) + " %"; Graph { width: parent.width; height: 150; values: Sys.cpuHist } }
            Group { title: qsTr("Memory"); note: (Sys.memUsed / 1048576).toFixed(2) + qsTr(" of ") + (Sys.memTotal / 1048576).toFixed(1) + qsTr(" GB") + (Sys.swapTotal ? qsTr("   Swap ") + (Sys.swapUsed / 1048576).toFixed(2) + qsTr(" GB") : ""); Graph { width: parent.width; height: 150; values: Sys.memHist; tone: "#5aa9ff" } }
            Group { title: qsTr("Performance profile"); Rowi { label: qsTr("Glass"); Choice { options: [["auto", qsTr("Automatic")], ["full", qsTr("Full Glass")], ["balanced", qsTr("Balanced")], ["ultra", qsTr("Ultra Lite")]]; value: Config.d.profile; onPicked: v => Config.d.profile = v } } }
        } }
        Component { id: procs; Item {
            id: pr
            property var list: []
            property string sort: "cpu"
            Run { id: ps; onDone: (o, c) => pr.list = o.trim().split("\n").map(l => { const p = l.trim().split(/\s+/); return { pid: +p[0], user: p[1], cpu: +p[2], mem: +p[3], name: p.slice(4).join(" ") } }) }
            Timer { interval: 3000; repeat: true; running: true; triggeredOnStart: true; onTriggered: ps.go(["ps", "-eo", "pid,user,pcpu,rss,comm", "--no-headers", "--sort=" + (pr.sort === "cpu" ? "-pcpu" : "-rss")]) }
            Row { anchors.left: parent.left; anchors.leftMargin: 22; y: 0; spacing: 8; Choice { options: [["cpu", qsTr("By processor")], ["mem", qsTr("By memory")]]; value: pr.sort; onPicked: v => pr.sort = v } T { text: pr.list.length + qsTr(" processes"); size: 12; dim: true; height: 32; leftPadding: 10 } }
            ListView { id: pl; anchors { fill: parent; topMargin: 44; leftMargin: 22; rightMargin: 22; bottomMargin: 14 } clip: true; model: pr.list.slice(0, 80); boundsBehavior: Flickable.StopAtBounds
                delegate: Rectangle { required property var modelData; width: pl.width; height: 38; radius: 10; color: ph.hovered ? Theme.hover : "transparent"; HoverHandler { id: ph }
                    T { anchors.left: parent.left; anchors.leftMargin: 12; width: 280; height: 38; text: modelData.name; size: 13; weight: 520 } T { anchors.left: parent.left; anchors.leftMargin: 310; width: 90; height: 38; text: modelData.user; size: 12; dim: true } T { anchors.left: parent.left; anchors.leftMargin: 420; width: 80; height: 38; text: modelData.cpu.toFixed(1) + " %"; size: 13; horizontalAlignment: Text.AlignRight } T { anchors.left: parent.left; anchors.leftMargin: 520; width: 110; height: 38; text: Sys.kb(modelData.mem); size: 13; horizontalAlignment: Text.AlignRight }
                    Btn { property bool sure: false; visible: ph.hovered && modelData.pid > 400 && modelData.user !== "root"; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } size: 30; text: sure ? qsTr("Really end it?") : qsTr("End"); kind: sure ? "accent" : "fill"; onClicked: { if (!sure) { sure = true; return } Quickshell.execDetached(["kill", String(modelData.pid)]) } } } }
        } }
        Component { id: inspector; PageScroll {
            id: ri
            property var apps: []; property var boots: []; property var svcs: []
            Run { id: insp; onDone: (o, c) => { const a = [], s = [], b = []; for (const l of o.trim().split("\n")) { const p = l.split("\t"); if (p[0] === "app") a.push(p); else if (p[0] === "svc") s.push(p); else if (p[0] === "boot") b.push(p) } ri.apps = a; ri.svcs = s; ri.boots = b } }
            Timer { interval: 5000; repeat: true; running: true; triggeredOnStart: true; onTriggered: { insp.go(["/usr/lib/sputnik/inspect"]); memr.go(["/usr/lib/sputnik/memory"]) } }
            Group { id: mg; title: qsTr("Where the memory is"); note: qsTr("File cache is not counted as used: programs get it back at once"); property var v: ({})
                Run { id: memr; onDone: (o, c) => { const r = {}; for (const l of o.trim().split("\n")) { const i = l.indexOf("="); r[l.slice(0, i)] = +l.slice(i + 1) } mg.v = r } }
                Repeater { model: [[qsTr("Programs"), "programs"], [qsTr("Shared and graphics"), "shared"], [qsTr("System"), "system"], [qsTr("Files of the live session"), "live"], [qsTr("Compressed memory"), "swapram"], [qsTr("File cache (free when needed)"), "cache"]]
                    Rowi { required property var modelData; readonly property real kb: mg.v[modelData[1]] ?? 0; visible: kb > 0 || modelData[1] === "programs"; height: 34; label: modelData[0]; Meter { width: 160; height: 5; anchors.verticalCenter: parent.verticalCenter; value: kb / (mg.v.total ?? 1) } T { width: 90; text: Sys.kb(kb); size: 13; horizontalAlignment: Text.AlignRight } T { width: 70 } } } }
            Group { title: qsTr("Programs and desktop parts"); note: qsTr("Measured now. Shared memory is counted once")
                Repeater { model: ri.apps; Rowi { required property var modelData; height: 34; label: modelData[1]; Meter { width: 160; height: 5; anchors.verticalCenter: parent.verticalCenter; value: Math.min(1, modelData[2] / 1024 / 600) } T { width: 90; text: Sys.kb(+modelData[2]); size: 13; horizontalAlignment: Text.AlignRight } T { width: 70; text: modelData[3] + " %"; size: 13; dim: true; horizontalAlignment: Text.AlignRight } } } }
            Group { title: qsTr("System services"); note: qsTr("Memory")
                Repeater { model: ri.svcs; Rowi { required property var modelData; height: 32; label: modelData[1]; T { text: Sys.bytes(+modelData[2]); size: 13; dim: true } } } }
            Group { title: qsTr("Slowest parts of the start")
                Repeater { model: ri.boots; Rowi { required property var modelData; height: 32; label: modelData[2]; T { text: modelData[1]; size: 13; dim: true } } } }
        } }
        Component { id: storage; PageScroll {
            Repeater { model: Sys.disks
                Group { required property var modelData; title: modelData.mount === "/" ? "System (/)" : modelData.mount; note: modelData.dev
                    Meter { width: parent.width; height: 10; value: modelData.used / modelData.size; tone: modelData.used / modelData.size > 0.9 ? Theme.error : Theme.accent }
                    Rowi { label: Sys.bytes(modelData.used) + qsTr(" used, ") + Sys.bytes(modelData.avail) + qsTr(" free of ") + Sys.bytes(modelData.size); Btn { text: qsTr("Open"); kind: "fill"; size: 32; onClicked: Apps.run(["thunar", modelData.mount]) } } } }
            Group { id: cl; title: qsTr("Clean up"); property string msg: ""
                Run { id: clean; onDone: (o, c) => cl.msg = c === 0 ? qsTr("Done") : qsTr("Not changed") }
                Rowi { label: qsTr("Package cache"); note: cl.msg || qsTr("Removes old downloaded packages, keeps the installed versions"); Btn { text: qsTr("Clean"); kind: "fill"; onClicked: clean.go(["pkexec", "/usr/bin/paccache", "-rk1"]) } }
                Rowi { label: qsTr("Trash"); Btn { text: qsTr("Open trash"); kind: "fill"; onClicked: Apps.run(["thunar", "trash:///"]) } } }
        } }
        Component { id: network; PageScroll {
            Group { title: qsTr("Connection"); note: Net.online ? qsTr("Online") : qsTr("Offline")
                Rowi { label: Net.label; note: "↓ " + Sys.bytes(Sys.down) + "/s   ↑ " + Sys.bytes(Sys.up) + "/s" }
                Repeater { model: Net.devices; Rowi { required property var modelData; label: modelData.name; note: (modelData.address || "") + (modelData.linkSpeed ? "  ·  " + modelData.linkSpeed + " Mb/s" : ""); T { text: modelData.connected ? qsTr("Connected") : qsTr("Not connected"); size: 13; dim: true } } } }
            Group { visible: Net.hasWifi; title: qsTr("Wi-Fi"); Rowi { label: qsTr("Wi-Fi"); Toggle { on: Net.wifiOn; onToggled: v => Net.setWifi(v) } } T { width: parent.width; height: 30; text: qsTr("Choose a network from quick settings in the top bar"); size: 12; dim: true } }
            Group { id: ips; title: qsTr("Addresses"); property var l: []; Run { auto: true; command: ["ip", "-br", "addr"]; onDone: (o, c) => ips.l = o.trim().split("\n").filter(x => !x.startsWith("lo ")) } Repeater { model: ips.l; Rowi { required property string modelData; height: 34; label: modelData.split(/\s+/)[0]; T { text: modelData.split(/\s+/).slice(2).join("   "); size: 13; dim: true } } } }
        } }
        Component { id: downloads; Item { Column { anchors.centerIn: parent; spacing: 14
            AppIcon { name: "sputnik-downloads"; size: 72; anchors.horizontalCenter: parent.horizontalCenter } T { text: qsTr("Download Station"); size: 20; weight: 640; anchors.horizontalCenter: parent.horizontalCenter }
            Btn { text: qsTr("Open"); kind: "accent"; size: 40; anchors.horizontalCenter: parent.horizontalCenter; onClicked: Actions.app("downloads") } } } }
        Component { id: workspaces; PageScroll {
            Group { title: qsTr("Workspaces")
                Repeater { model: Hypr.wsCount; Rowi { required property int index; label: qsTr("Workspace ") + (index + 1); note: Hypr.windows.filter(t => t.workspace?.id === index + 1).map(t => t.title).join(", ") || qsTr("Empty")
                    Field { width: 170; hint: "Name"; text: Config.d.workspaceNames[String(index + 1)] ?? ""; onAccepted: t => { const m = Object.assign({}, Config.d.workspaceNames); if (t.trim()) m[String(index + 1)] = t.trim(); else delete m[String(index + 1)]; Config.d.workspaceNames = m } } Btn { text: qsTr("Go"); kind: "fill"; onClicked: Hypr.go(index + 1) } } } }
            Group { title: qsTr("Constellations"); Rowi { label: qsTr("Collections of apps, files and links"); Btn { text: qsTr("Open"); kind: "fill"; onClicked: Actions.app("constellations") } } }
        } }
        Component { id: appearance; PageScroll {
            Group { title: qsTr("Appearance"); Rowi { label: qsTr("Theme"); note: Theme.base.name; Btn { text: qsTr("Control Center"); kind: "accent"; onClicked: Actions.app("settings") } } Rowi { label: qsTr("Adapt colors to the wallpaper"); Toggle { on: Config.d.adaptive; onToggled: v => Config.d.adaptive = v } } Rowi { label: qsTr("Show widgets"); Toggle { on: Config.d.showWidgets; onToggled: v => Config.d.showWidgets = v } } }
        } }
        Component { id: updates; PageScroll {
            id: up
            property var list: []
            property string msg: qsTr("Not checked yet")
            Run { id: chk; onDone: (o, c) => { up.list = o.trim() ? o.trim().split("\n") : []; up.msg = c === 0 ? up.list.length + qsTr(" updates") : c === 2 ? qsTr("Everything is up to date") : qsTr("Could not check: no connection to the package servers") } }
            Group { title: qsTr("System updates"); note: chk.running ? qsTr("Checking…") : up.msg
                Rowi { label: qsTr("Arch updates the whole system at once"); note: qsTr("Sputnik never installs part of an update"); Btn { text: qsTr("Check"); kind: "fill"; enabled: !chk.running; onClicked: chk.go(["checkupdates", "--nocolor"]) } Btn { text: qsTr("Update now"); kind: "accent"; enabled: up.list.length > 0; onClicked: Actions.app("software", "updates") } }
                Repeater { model: up.list.slice(0, 200); Rowi { required property string modelData; readonly property var p: modelData.split(" "); height: 32; label: p[0]; T { text: p[1] + "  →  " + (p[3] ?? ""); size: 12; dim: true; font.family: Theme.mono } } } }
        } }
        Component { id: preview; PageScroll {
            id: fp
            property string title: ""; property string body: ""; property bool bad: false
            Run { id: sim; onDone: (o, c) => { fp.bad = c !== 0; fp.body = (o.trim() || sim.err.trim() || qsTr("Nothing would change.")) } }
            T { width: parent.width; text: qsTr("See what an action would do before doing it. Nothing here changes your system."); size: 13; dim: true; height: 28 }
            Group { title: qsTr("Packages")
                Rowi { label: qsTr("Installing"); Field { id: pi; width: 220; hint: qsTr("Package name") } Btn { text: qsTr("Preview"); kind: "fill"; onClicked: if (/^[\w@.+-]+$/.test(pi.text)) { fp.title = qsTr("If you install ") + pi.text; sim.go(["/usr/lib/sputnik/future-preview", "install", pi.text]) } } }
                Rowi { label: qsTr("Removing"); Field { id: prm; width: 220; hint: qsTr("Package name") } Btn { text: qsTr("Preview"); kind: "fill"; onClicked: if (/^[\w@.+-]+$/.test(prm.text)) { fp.title = qsTr("If you remove ") + prm.text; sim.go(["/usr/lib/sputnik/future-preview", "remove", prm.text]) } } }
                Rowi { label: qsTr("Updating the system"); Btn { text: qsTr("Preview"); kind: "fill"; onClicked: { fp.title = qsTr("If you update now"); sim.go(["/usr/lib/sputnik/future-preview", "update"]) } } } }
            Group { title: qsTr("Files"); Rowi { label: qsTr("Deleting a folder"); Btn { text: qsTr("Choose…"); kind: "fill"; onClicked: fpick.go(["/usr/lib/sputnik/pick-file", "folder"]) } } Run { id: fpick; onDone: (o, c) => { if (o.trim()) { fp.title = qsTr("If you delete ") + o.trim().split("/").pop(); sim.go(["/usr/lib/sputnik/future-preview", "delete", o.trim()]) } } } }
            Group { visible: fp.title !== ""; title: sim.running ? qsTr("Working it out…") : fp.title; T { width: parent.width; text: fp.body; size: 12; font.family: Theme.mono; wrapMode: Text.WrapAnywhere; elide: Text.ElideNone; maximumLineCount: 120; lineHeight: 1.25; color: fp.bad ? Theme.warning : Theme.text; bottomPadding: 8 } }
        } }
        Component { id: security; PageScroll {
            id: se
            property var rows: []
            Run { auto: true; command: ["/usr/lib/sputnik/security-check"]; onDone: (o, c) => se.rows = o.trim().split("\n").map(l => l.split("\t")) }
            Group { title: qsTr("Security check"); note: qsTr("Read from this system just now")
                Repeater { model: se.rows; Rowi { required property var modelData; label: modelData[1] ?? ""; note: modelData[2] ?? ""; Icon { name: modelData[0] === "ok" ? "check_circle" : modelData[0] === "warn" ? "warning" : "info"; size: 22; color: modelData[0] === "ok" ? Theme.success : modelData[0] === "warn" ? Theme.warning : Theme.text2 } } } }
        } }
        Component { id: recovery; PageScroll {
            id: tm
            property var snaps: []
            property string state_: qsTr("Checking…")
            property string msg: ""
            function load() { ls.go(["sputnik-timemachine", "list"]) }
            Component.onCompleted: load()
            Run { id: ls; onDone: (o, c) => { if (c === 3) { tm.state_ = "unsupported"; return } tm.state_ = "ok"; tm.snaps = o.trim() ? o.trim().split("\n").map(l => l.split("\t")) : [] } }
            Run { id: act; onDone: (o, c) => { tm.msg = c === 0 ? o.trim().split("\n").pop() : (act.err.trim().split("\n").pop() || qsTr("Cancelled")); tm.load() } }
            Group { visible: tm.state_ === "unsupported"; title: qsTr("Snapshots are not available here"); T { width: parent.width; text: qsTr("System Time Machine needs Sputnik installed on a Btrfs disk. A live session, or a system on another file system, cannot roll back. Export your settings from Personalization instead."); size: 13; dim: true; wrapMode: Text.Wrap; elide: Text.ElideNone; maximumLineCount: 5; bottomPadding: 10 } }
            Group { visible: tm.state_ === "ok"; title: qsTr("System Time Machine"); note: tm.msg
                T { width: parent.width; text: qsTr("A snapshot keeps the system and programs as they are now. Your files in Home are not part of it, so restoring never loses documents."); size: 13; dim: true; wrapMode: Text.Wrap; elide: Text.ElideNone; maximumLineCount: 4 }
                Rowi { label: qsTr("New snapshot"); Field { id: sn; width: 220; hint: qsTr("What is it for?") } Btn { text: qsTr("Create"); kind: "accent"; enabled: !act.running; onClicked: { act.go(["pkexec", "/usr/bin/sputnik-timemachine", "create", sn.text || "Manual"]); sn.text = "" } } }
                Repeater { model: tm.snaps; Rowi { required property var modelData; label: modelData[2] || qsTr("Snapshot"); note: modelData[1]
                    Btn { property bool sure: false; text: sure ? qsTr("Restore and restart?") : qsTr("Restore"); kind: sure ? "accent" : "fill"; size: 34; onClicked: { if (!sure) { sure = true; return } act.go(["pkexec", "/usr/bin/sputnik-timemachine", "restore", modelData[0]]) } }
                    Btn { icon: "delete"; size: 34; onClicked: act.go(["pkexec", "/usr/bin/sputnik-timemachine", "delete", modelData[0]]) } } } }
        } }
        Component { id: recorder; PageScroll {
            id: fr
            property string which: "errors"
            property string body: ""
            onWhichChanged: get.go(["/usr/lib/sputnik/flight-recorder", which])
            Component.onCompleted: get.go(["/usr/lib/sputnik/flight-recorder", which])
            Run { id: get; onDone: (o, c) => fr.body = o.trim() || qsTr("Nothing recorded.") }
            Choice { options: [["errors", qsTr("Errors")], ["crashes", qsTr("Crashes")], ["installs", qsTr("Installed")], ["updates", qsTr("Updated")], ["desktop", qsTr("Desktop log")]]; value: fr.which; onPicked: v => fr.which = v }
            Group { title: ({ errors: qsTr("System errors since start"), crashes: qsTr("Programs that crashed"), installs: qsTr("Installed and removed"), updates: qsTr("Update history"), desktop: qsTr("Desktop start log") })[fr.which]; note: qsTr("Stays on this computer"); T { width: parent.width; text: fr.body; size: 11.5; font.family: Theme.mono; wrapMode: Text.WrapAnywhere; elide: Text.ElideNone; maximumLineCount: 300; lineHeight: 1.25; bottomPadding: 8; verticalAlignment: Text.AlignTop } }
        } }
        Component { id: developer; PageScroll {
            id: dv
            property var tools: []
            Run { auto: true; command: ["sh", "-c", "for p in git python nodejs rust go cmake gcc docker neovim code; do if pacman -Q $p >/dev/null 2>&1; then echo \"1 $p $(pacman -Q $p | cut -d' ' -f2)\"; else echo \"0 $p\"; fi; done"]; onDone: (o, c) => dv.tools = o.trim().split("\n").map(l => l.split(" ")) }
            Group { title: qsTr("Tools"); note: qsTr("Not installed by default, to keep Sputnik small"); Repeater { model: dv.tools; Rowi { required property var modelData; height: 38; label: modelData[1]; T { visible: modelData[0] === "1"; text: modelData[2] ?? ""; size: 12; dim: true } Btn { visible: modelData[0] === "0"; text: qsTr("Get"); kind: "fill"; size: 30; onClicked: Actions.app("software", modelData[1]) } } } }
            Group { title: qsTr("Try things safely"); Rowi { label: qsTr("Parallel Reality"); note: qsTr("Experiment on a copy of a project"); Btn { text: qsTr("Open"); kind: "fill"; onClicked: Actions.app("reality") } } Rowi { label: qsTr("Terminal"); Btn { text: qsTr("Open"); kind: "fill"; onClicked: Apps.run(["xfce4-terminal"]) } } }
        } }
        Component { id: about; PageScroll {
            Item { width: parent.width; height: 170; Star { id: st; dim: 84; anchors.horizontalCenter: parent.horizontalCenter; y: 4 } T { anchors.horizontalCenter: parent.horizontalCenter; y: 98; text: "Sputnik OS"; size: 26; weight: 640 } T { anchors.horizontalCenter: parent.horizontalCenter; y: 134; text: qsTr("Zero Gravity 0.6  ·  Arch Reborn ") + (shell.info.version ?? ""); size: 14; dim: true } }
            Group { Repeater { model: [[qsTr("Edition"), "os"], [qsTr("Computer"), "host"], [qsTr("Processor"), "cpu"], [qsTr("Graphics"), "gpu"], [qsTr("Memory"), "ram"], [qsTr("Kernel"), "kernel"], [qsTr("Window manager"), "hyprland"], [qsTr("Shell"), "quickshell"], ["Qt", "qt"], [qsTr("Packages"), "packages"], [qsTr("Boot time"), "boot"]]; Rowi { required property var modelData; label: modelData[0]; height: 36; T { text: shell.info[modelData[1]] || "–"; size: 13; dim: true; width: Math.min(implicitWidth, 520) } } } }
            T { width: parent.width; height: 30; text: qsTr("Built on Arch Linux. Arch Linux, Firefox and other names belong to their owners."); size: 11; dim: true; horizontalAlignment: Text.AlignHCenter }
        } }
    }
}
