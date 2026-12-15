//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.common
import qs.ui

ShellRoot {
    id: shell
    property int step: 0
    property var disks: []
    property var disk: null
    property string mode: ""                // "alongside" (dual boot) or "erase"; erasing a disk with something on it is never preselected
    readonly property bool dual: mode === "alongside"
    readonly property string other: disk?.system === "windows" ? "Windows" : qsTr("the other system")
    function choose(d) { if (disk?.dev !== d.dev) agreed = false; disk = d; mode = d.along === "ok" ? "alongside" : d.parts === 0 ? "erase" : "" }
    function setMode(m) { if (mode !== m) agreed = false; mode = m }
    onStepChanged: if (step === 3) look.go()          // space may have been made, or a drive plugged in, since the last look
    property string lang: Lang.code === "ar" ? "ar_BH.UTF-8" : "en_US.UTF-8"
    property string kb: Config.d.kbLayout.split(",")[0]
    property string zone: "UTC"
    property var zones: []
    property string full: ""; property string user: ""; property string pass: ""; property string pass2: ""; property string host: "sputnik"
    property bool agreed: false
    property int pct: 0
    property string status: ""
    property string log: ""
    property bool failed: false
    readonly property string userError: !/^[a-z][a-z0-9_-]{0,30}$/.test(user) ? qsTr("The account name uses small letters, numbers, - and _") : ["root", "live", "greeter", "nobody"].includes(user) ? qsTr("That name is reserved") : pass.length < 6 ? qsTr("The password needs at least 6 characters") : pass !== pass2 ? qsTr("The passwords are different") : !/^[a-zA-Z0-9-]{1,40}$/.test(host) ? qsTr("The computer name uses letters, numbers and -") : ""
    readonly property bool ready: [true, true, true, disk !== null && mode !== "", userError === "", agreed][step] ?? false
    Run { id: look; auto: true; command: ["/usr/lib/sputnik/installer", "disks"]; onDone: (o, c) => {
        shell.disks = o.trim() ? o.trim().split("\n").map(l => { const p = l.split("\t"); return { dev: p[0], size: p[1], model: p[2], parts: +p[3], system: p[4], locked: p[5] === "1", along: p[6], free: p[7], busy: p[8] === "1" } }) : []
        const now = shell.disk ? shell.disks.find(d => d.dev === shell.disk.dev) : null
        if (!now) { shell.disk = null; shell.mode = "" } else { shell.disk = now; if (shell.dual && now.along !== "ok" || shell.mode === "erase" && now.busy) shell.mode = "" }
    } }
    Run { auto: true; command: ["sh", "-c", "timedatectl list-timezones; timedatectl show -p Timezone --value"]; onDone: (o, c) => { const l = o.trim().split("\n"); shell.zones = l.slice(0, -1) } }
    function begin() {
        step = 6; failed = false; log = ""; pct = 0
        job.stdinEnabled = true; job.running = true
        job.write(JSON.stringify({ mode: mode, disk: disk.dev, lang: lang, kb: kb, zone: zone, full: full || user, user: user, pass: pass, host: host }) + "\n"); job.stdinEnabled = false
        pass = ""; pass2 = ""
    }
    Process {
        id: job
        command: ["pkexec", "/usr/lib/sputnik/installer", "install"]
        stdout: SplitParser { onRead: l => { const m = /^PROGRESS (\d+) (.*)$/.exec(l); if (m) { shell.pct = +m[1]; shell.status = qsTr(m[2]) } else shell.log = (shell.log + l + "\n").slice(-6000) } }
        stderr: SplitParser { onRead: l => shell.log = (shell.log + l + "\n").slice(-6000) }
        onExited: c => { if (c === 0) { shell.pct = 100; shell.step = 7 } else shell.failed = true }
    }
    AppWindow {
        id: win
        name: qsTr("Install Sputnik OS"); iconName: "sputnik-installer"; w: 900; h: 640
        pages: [{ id: "m", name: "Install", icon: "download", page: m }]
        Component { id: m; Item {
            id: root
            component Head: Column { property string a; property string b; spacing: 4; bottomPadding: 14; anchors.left: parent.left; T { anchors.left: parent.left; text: parent.a; size: 24; weight: 640 } T { anchors.left: parent.left; text: parent.b; size: 14; dim: true } }
            component Pick: Rectangle { id: pk; property bool on: false; property bool can: true; opacity: can ? 1 : 0.5; property string label; property string note: ""; signal tapped(); width: parent.width; height: note ? 54 : 42; radius: 12; color: on ? Theme.alpha(Theme.accent, 0.4) : pkt.hot ? Theme.hover : Theme.fill; T { anchors.left: parent.left; anchors.leftMargin: 16; y: pk.note ? 8 : 11; text: pk.label; size: 14; weight: 540; width: parent.width - 30 } T { anchors.left: parent.left; anchors.leftMargin: 16; y: 29; visible: pk.note !== ""; text: pk.note; size: 12; dim: true; width: parent.width - 30 } Tap { id: pkt; anchors.fill: parent; enabled: pk.can; onClicked: pk.tapped() } }
            Item { anchors { fill: parent; leftMargin: 60; rightMargin: 60; bottomMargin: 84 }
                Loader { anchors.fill: parent; sourceComponent: [i0, i1, i2, i3, i4, i5, i6, i7][shell.step] } }
            Component { id: i0; Item { Column { width: parent.width; spacing: 8; Head { a: qsTr("Language"); b: qsTr("For the desktop, the login screen and programs") }
                Grid { width: parent.width; columns: 2; spacing: 8; Repeater { model: [["en_US.UTF-8", qsTr("English (United States)")], ["en_GB.UTF-8", qsTr("English (United Kingdom)")], ["ar_BH.UTF-8", "العربية"]]; Pick { required property var modelData; width: (parent.width - 8) / 2; label: modelData[1]; on: shell.lang === modelData[0]; onTapped: { shell.lang = modelData[0]; Lang.set(modelData[0].startsWith("ar") ? "ar" : "en"); if (modelData[0].startsWith("ar")) { shell.kb = "ara"; if (shell.zone === "UTC") shell.zone = "Asia/Bahrain" } } } } } } } }
            Component { id: i1; Item { Column { width: parent.width; spacing: 8; Head { a: qsTr("Keyboard"); b: qsTr("Type in the box to test it") }
                Grid { width: parent.width; columns: 2; spacing: 8; Repeater { model: [["us", qsTr("English (US)")], ["gb", qsTr("English (UK)")], ["ara", qsTr("Arabic (with English)")], ["de", qsTr("German")], ["fr", qsTr("French")], ["es", qsTr("Spanish")], ["ru", qsTr("Russian (with English)")], ["it", qsTr("Italian")]]; Pick { required property var modelData; width: (parent.width - 8) / 2; label: modelData[1]; on: shell.kb === modelData[0]; onTapped: { shell.kb = modelData[0]; Hypr.lua(`hl.config({ input = { kb_layout = "${["ara", "ru"].includes(modelData[0]) ? "us," + modelData[0] : modelData[0] === "us" ? "us,ara" : modelData[0]}" } })`) } } } }
                Field { width: parent.width; hint: qsTr("Test here") } } } }
            Component { id: i2; Item { Column { id: zc; width: parent.width; Head { a: qsTr("Time zone"); b: shell.zone } Field { width: parent.width; icon: "search"; hint: qsTr("Type a city, for example Bahrain"); onEdited: t => zl.q = t.toLowerCase() } }
                ListView { id: zl; property string q: ""; anchors { top: zc.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom } clip: true; spacing: 4; model: shell.zones.filter(z => !q || z.toLowerCase().replace(/_/g, " ").includes(q)); delegate: Pick { required property string modelData; width: zl.width; label: modelData.replace(/_/g, " "); on: shell.zone === modelData; onTapped: shell.zone = modelData } } } }
            Component { id: i3; Scroll { Column { id: dc; width: parent.width - 14; spacing: 8; Head { a: qsTr("Where to install"); b: qsTr("Choose a disk, then how to use it") }
                Repeater { model: shell.disks; Pick { required property var modelData; height: 60; label: modelData.model + "   " + modelData.size
                    note: modelData.dev + "  ·  " + (modelData.system === "windows" ? qsTr("Windows is on it") : modelData.parts ? qsTr("%1 partitions").arg(modelData.parts) : qsTr("Empty")) + (modelData.parts ? "  ·  " + qsTr("%1 free").arg(modelData.free) : ""); on: shell.disk?.dev === modelData.dev; onTapped: shell.choose(modelData) } }
                T { visible: !shell.disks.length; text: qsTr("No disk with at least 10 GB was found."); size: 14; color: Theme.warning; height: 40 }
                Column { visible: (shell.disk?.parts ?? 0) > 0; width: parent.width; spacing: 8; topPadding: 10
                    Pick { height: 64; can: shell.disk?.along === "ok"; on: shell.dual; onTapped: shell.setMode("alongside")
                        label: shell.disk?.system === "windows" ? qsTr("Keep Windows and install next to it (dual boot)") : qsTr("Keep what is there and install next to it (dual boot)")
                        note: shell.disk?.along === "ok" ? qsTr("Uses the %1 of free space. You choose the system each time the computer starts.").arg(shell.disk.free) : shell.disk?.along === "space" ? qsTr("There is not enough free space yet: at least 15 GB, better 40 GB") : shell.disk?.along === "uefi" ? qsTr("Start the flash drive in UEFI mode to use this (boot menu, entry with \"UEFI\")") : qsTr("Not possible on this disk: it uses the old partition layout (MBR) or has no EFI partition") }
                    Pick { height: 64; can: !(shell.disk?.busy ?? false); on: shell.mode === "erase"; onTapped: shell.setMode("erase"); label: qsTr("Erase the whole disk"); note: shell.disk?.busy ? qsTr("The disk is in use. Eject it in Files first.") : shell.disk?.system === "windows" ? qsTr("Windows and all files on this disk are deleted") : qsTr("Everything on this disk is deleted") }
                    Group { visible: shell.disk?.along === "space" && shell.disk?.system === "windows"; title: qsTr("How to make room in Windows"); note: qsTr("Windows does it itself, so its files stay safe")
                        Repeater { model: [qsTr("Make a copy of important files, then start Windows."), qsTr("Right-click the Start button and open Disk Management."), qsTr("Right-click drive C: and choose Shrink Volume."), qsTr("Enter 40000 (that is 40 GB) or more, and press Shrink."), qsTr("Leave the new space \"Unallocated\": do not create a drive in it."), qsTr("Shut down, start from the flash drive and open this installer again.")]
                            T { required property int index; required property string modelData; width: parent.width; height: implicitHeight + 8; text: (index + 1) + ".  " + modelData; size: 13; wrapMode: Text.Wrap } } } } } } }
            Component { id: i4; Item { Column { width: 460; spacing: 10; Head { a: qsTr("Your account"); b: qsTr("This account can manage the computer") }
                Field { width: parent.width; icon: "person"; hint: qsTr("Your name"); text: shell.full; onEdited: t => { shell.full = t; shell.user = t.toLowerCase().normalize("NFD").replace(/[^a-z0-9]/g, "").slice(0, 20) } }
                Field { width: parent.width; icon: "alternate_email"; hint: qsTr("Account name"); text: shell.user; onEdited: t => shell.user = t }
                Field { width: parent.width; icon: "lock"; hint: qsTr("Password"); password: true; text: shell.pass; onEdited: t => shell.pass = t }
                Field { width: parent.width; icon: "lock"; hint: qsTr("Password again"); password: true; text: shell.pass2; onEdited: t => shell.pass2 = t }
                Field { width: parent.width; icon: "computer"; hint: qsTr("Computer name"); text: shell.host; onEdited: t => shell.host = t }
                T { width: parent.width; text: shell.user || shell.pass ? shell.userError : ""; size: 13; color: Theme.warning } } } }
            Component { id: i5; Item { Column { width: parent.width; spacing: 12; Head { a: qsTr("Ready to install"); b: qsTr("Check this before you go on") }
                Group { Repeater { model: [[qsTr("Disk"), shell.disk?.model + " (" + shell.disk?.dev + ", " + shell.disk?.size + ")"], [qsTr("How"), shell.dual ? qsTr("Next to %1, in %2 of free space").arg(shell.other).arg(shell.disk?.free ?? "") : qsTr("The whole disk is erased")], [qsTr("Account"), shell.user], [qsTr("Computer name"), shell.host], [qsTr("Language"), shell.lang], [qsTr("Keyboard"), shell.kb], [qsTr("Time zone"), shell.zone], [qsTr("File system"), qsTr("Btrfs, with snapshots for System Time Machine")]]; Rowi { required property var modelData; height: 36; label: modelData[0]; T { text: modelData[1]; size: 13; dim: true } } } }
                T { visible: shell.dual && (shell.disk?.locked ?? false); width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.warning; text: qsTr("Windows is encrypted with BitLocker and may ask for its recovery key after this. Find the key first: account.microsoft.com/devices/recoverykey") }
                Row { spacing: 12; Toggle { on: shell.agreed; onToggled: v => shell.agreed = v; anchors.verticalCenter: parent.verticalCenter } T { text: shell.dual ? (shell.disk?.locked ? qsTr("I have the recovery key. Install next to %1").arg(shell.other) : qsTr("Install next to %1. My important files are backed up").arg(shell.other)) : qsTr("Erase ") + (shell.disk?.dev ?? "") + qsTr(" and everything on it"); size: 14; weight: 600; color: shell.dual ? Theme.text : Theme.warning; height: 30 } } } } }
            Component { id: i6; Item { Column { anchors.centerIn: parent; width: parent.width; spacing: 16
                Star { dim: 84; anchors.horizontalCenter: parent.horizontalCenter; SequentialAnimation on scale { running: !shell.failed && Motion.on; loops: Animation.Infinite; NumberAnimation { to: 1.06; duration: 1100; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 1100; easing.type: Easing.InOutSine } } }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: shell.failed ? qsTr("The installation stopped") : qsTr("Installing Sputnik"); size: 22; weight: 640; color: shell.failed ? Theme.error : Theme.text }
                Meter { width: parent.width; height: 8; value: shell.pct / 100; tone: shell.failed ? Theme.error : Theme.accent }
                T { anchors.horizontalCenter: parent.horizontalCenter; text: shell.failed ? shell.log.trim().split("\n").slice(-4).join("\n") : shell.status + "   " + shell.pct + " %"; size: 13; dim: true; width: Math.min(implicitWidth, parent.width); elide: Text.ElideNone; wrapMode: Text.Wrap; maximumLineCount: 6 }
                Btn { visible: shell.failed; anchors.horizontalCenter: parent.horizontalCenter; text: qsTr("Back"); kind: "fill"; size: 38; onClicked: shell.step = 3 } } } }
            Component { id: i7; Item { Column { anchors.centerIn: parent; spacing: 14; Icon { name: "check_circle"; size: 76; color: Theme.success; anchors.horizontalCenter: parent.horizontalCenter } T { anchors.horizontalCenter: parent.horizontalCenter; text: qsTr("Sputnik is installed"); size: 26; weight: 640 } T { anchors.horizontalCenter: parent.horizontalCenter; text: shell.dual ? qsTr("Remove the install medium, then restart. A menu lets you choose between Sputnik and %1.").arg(shell.other) : qsTr("Remove the install medium, then restart."); size: 15; dim: true } Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 10; topPadding: 10; Btn { text: qsTr("Keep trying it"); kind: "fill"; size: 42; onClicked: Qt.quit() } Btn { text: qsTr("Restart now"); kind: "accent"; size: 42; onClicked: Actions.reboot() } } } } }
            Btn { visible: shell.step > 0 && shell.step < 6; anchors { left: parent.left; bottom: parent.bottom; margins: 24; leftMargin: 60 } size: 42; text: qsTr("Back"); kind: "fill"; onClicked: shell.step-- }
            Btn { visible: shell.step < 6; anchors { right: parent.right; bottom: parent.bottom; margins: 24; rightMargin: 60 } size: 42; text: shell.step === 5 ? (shell.dual ? qsTr("Install next to %1").arg(shell.other) : qsTr("Erase disk and install")) : qsTr("Continue"); kind: "accent"; enabled: shell.ready; onClicked: shell.step === 5 ? shell.begin() : shell.step++ }
            Row { visible: shell.step < 6; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 42 } spacing: 7; Repeater { model: 6; Rectangle { required property int index; width: 7; height: 7; radius: 4; color: index <= shell.step ? Theme.accent : Theme.text2; opacity: index <= shell.step ? 1 : 0.4 } } }
        } }
    }
}
