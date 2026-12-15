//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import qs.common
import qs.ui

ShellRoot {
    AppWindow {
        id: win
        name: qsTr("Download Station")
        iconName: "sputnik-downloads"
        w: 1000; h: 660
        pages: [
            { id: "all", name: qsTr("Downloads"), icon: "download", page: main, group: qsTr("Queue") },
            { id: "active", name: qsTr("In progress"), icon: "sync", page: main },
            { id: "done", name: qsTr("Finished"), icon: "check_circle", page: main },
            { id: "doc", name: qsTr("Documents"), icon: "description", page: main, group: qsTr("Categories") },
            { id: "image", name: qsTr("Pictures"), icon: "image", page: main },
            { id: "media", name: qsTr("Music and video"), icon: "play_circle", page: main },
            { id: "archive", name: qsTr("Archives"), icon: "folder_copy", page: main },
            { id: "program", name: qsTr("Programs and images"), icon: "apps", page: main },
            { id: "history", name: qsTr("History"), icon: "history", page: past, group: qsTr("More") },
            { id: "options", name: qsTr("Options"), icon: "tune", page: options } ]
        page: "all"
        header: Component { Row { spacing: 14; visible: Downloads.active > 0
            Icon { name: "speed"; size: 18; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
            T { text: Sys.bytes(Downloads.speed) + "/s"; size: 14; weight: 620; anchors.verticalCenter: parent.verticalCenter } } }
        Component.onCompleted: Downloads.watchers++

        Component { id: main; Item {
            id: root
            property string msg: ""
            property bool more: false
            readonly property string dir: Config.d.downloadDir || Config.home + "/Downloads"
            readonly property var shown: Downloads.list.filter(d => win.page === "all" ? true : win.page === "active" ? ["active", "waiting", "paused"].includes(d.status) : win.page === "done" ? d.status === "complete" : Downloads.kind(d.name) === win.page)
            Component.onCompleted: { const a = Quickshell.env("SPUTNIK_PAGE"); if (/^https?:/.test(a)) url.text = a }
            function start() {
                const u = url.text.trim()
                if (!/^https?:\/\/\S+$/i.test(u)) { msg = qsTr("Enter an address that starts with http:// or https://"); return }
                if (sum.text && !/^[0-9a-f]{64}$/i.test(sum.text.trim())) { msg = qsTr("A SHA-256 checksum has 64 characters"); return }
                Downloads.add(u, dir, sum.text.trim(), e => root.msg = e); url.text = ""; sum.text = ""; msg = ""
            }
            Card { id: top; anchors { left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 20 } height: root.more ? 152 : 66; clip: true
                Behavior on height { NumberAnimation { duration: Motion.widget; easing.type: Easing.OutCubic } }
                Row { id: go; anchors { right: parent.right; rightMargin: 14 } y: 13; spacing: 8
                    Btn { size: 40; icon: "content_paste"; kind: "fill"; onClicked: url.text = Quickshell.clipboardText }
                    Btn { size: 40; icon: root.more ? "expand_less" : "tune"; kind: "fill"; onClicked: root.more = !root.more }
                    Btn { size: 40; text: qsTr("Download"); icon: "download"; kind: "accent"; onClicked: root.start() } }
                Field { id: url; anchors { left: parent.left; leftMargin: 14; right: go.left; rightMargin: 10 } y: 13; height: 40; icon: "link"; hint: qsTr("Paste a web address"); onAccepted: root.start() }
                Row { anchors { left: parent.left; leftMargin: 14 } y: 64; spacing: 10; T { width: 130; height: 36; text: qsTr("Save to"); size: 13; dim: true } T { width: Math.max(60, top.width - 320); height: 36; text: root.dir.replace(Config.home, "~"); size: 13 } Btn { text: qsTr("Change"); kind: "fill"; size: 34; onClicked: dp.running = true } }
                Row { anchors { left: parent.left; leftMargin: 14 } y: 104; spacing: 10; T { width: 130; height: 36; text: qsTr("SHA-256 (optional)"); size: 13; dim: true } Field { id: sum; width: Math.max(80, top.width - 190); height: 36; size: 12; hint: qsTr("The download fails if the file does not match") } } }
            Process { id: dp; command: ["/usr/lib/sputnik/pick-file", "folder"]; stdout: StdioCollector { onStreamFinished: if (text.trim()) Config.d.downloadDir = text.trim() } }
            T { anchors { left: parent.left; leftMargin: 26; top: top.bottom; topMargin: 8 } width: parent.width - 52; text: root.msg; size: 12; color: Theme.warning; height: 18 }
            ListView {
                id: lv
                anchors { fill: parent; topMargin: top.height + 32; leftMargin: 20; rightMargin: 20; bottomMargin: 60 }
                clip: true; spacing: 9; boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: root.shown; objectProp: "gid" }
                add: Transition { NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: Motion.widget } }
                displaced: Transition { NumberAnimation { property: "y"; duration: Motion.widget; easing.type: Easing.OutCubic } }
                delegate: Card {
                    id: row
                    required property var modelData
                    readonly property bool busy: modelData.status === "active"
                    readonly property color tone: modelData.status === "error" ? Theme.error : modelData.status === "complete" ? Theme.success : modelData.status === "paused" ? Theme.warning : Theme.accent
                    width: lv.width; height: 88
                    Rectangle { id: bullet; anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter } width: 48; height: 48; radius: 14; color: Theme.alpha(row.tone, 0.2)
                        Icon { anchors.centerIn: parent; size: 27; name: modelData.status === "complete" ? "check_circle" : modelData.status === "error" ? "error" : modelData.status === "paused" ? "pause" : ({ doc: "description", image: "image", media: "play_circle", archive: "folder_copy", program: "apps" })[Downloads.kind(modelData.name)] ?? "download"; color: row.tone } }
                    Column { anchors { left: bullet.right; leftMargin: 16; right: acts.left; rightMargin: 16; verticalCenter: parent.verticalCenter } spacing: 5
                        T { width: parent.width; text: modelData.name; size: 14; weight: 580; elide: Text.ElideMiddle }
                        T { width: parent.width; text: modelData.line; size: 12; dim: true }
                        Row { width: parent.width; spacing: 12
                            Meter { width: parent.width - 60; height: 7; anchors.verticalCenter: parent.verticalCenter; value: modelData.progress; tone: row.tone }
                            T { width: 48; text: modelData.size ? Math.floor(modelData.progress * 100) + " %" : ""; size: 12; weight: 600; horizontalAlignment: Text.AlignRight } } }
                    Row { id: acts; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 4
                        Btn { size: 36; kind: "fill"; visible: ["active", "paused", "waiting"].includes(modelData.status); icon: modelData.status === "paused" ? "play_arrow" : "pause"; onClicked: Downloads.toggle(modelData) }
                        Btn { size: 36; kind: "fill"; visible: modelData.status === "error"; icon: "refresh"; onClicked: Downloads.retry(modelData) }
                        Btn { size: 36; kind: "fill"; visible: modelData.status === "complete"; icon: "folder"; onClicked: Apps.run(["thunar", modelData.dir]) }
                        Btn { size: 36; kind: "fill"; visible: modelData.status === "complete"; icon: "fingerprint"; onClicked: { root.msg = qsTr("Computing the checksum…"); hash.go(["sha256sum", "--", modelData.path]) } }
                        Btn { size: 36; kind: "fill"; icon: "close"; onClicked: Downloads.remove(modelData) } }
                }
            }
            Run { id: hash; onDone: (o, c) => { const h = o.split(" ")[0]; if (c === 0) Quickshell.clipboardText = h; root.msg = c === 0 ? qsTr("SHA-256 copied: %1").arg(h) : qsTr("Could not read that file") } }
            Column { visible: !root.shown.length; anchors.centerIn: lv; spacing: 10; Icon { name: "download"; size: 54; color: Theme.text2; opacity: 0.6; anchors.horizontalCenter: parent.horizontalCenter } T { anchors.horizontalCenter: parent.horizontalCenter; text: qsTr("Nothing here yet"); size: 15; dim: true } }
            Row { anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8; Btn { text: qsTr("Open folder"); icon: "folder"; kind: "fill"; onClicked: Apps.run(["thunar", root.dir]) } Btn { text: qsTr("Clear finished"); kind: "fill"; enabled: Downloads.list.some(d => d.status === "complete" || d.status === "error"); onClicked: Downloads.purge() } }
        } }
        Component { id: past; PageScroll {
            Group { title: qsTr("History"); note: Local.d.downloads.length ? "" : qsTr("Nothing here yet")
                Repeater { model: Local.d.downloads; Rowi { required property var modelData; label: modelData.name; note: (modelData.ok ? Sys.bytes(modelData.size) : modelData.error || qsTr("Failed")) + "  ·  " + Time.fmt(new Date(modelData.at), "d MMM, HH:mm")
                    Btn { visible: !modelData.ok; icon: "refresh"; size: 32; kind: "fill"; onClicked: { Downloads.add(modelData.uri, modelData.dir); win.page = "all" } }
                    Btn { visible: modelData.ok; icon: "folder"; size: 32; kind: "fill"; onClicked: Apps.run(["thunar", modelData.dir]) } } } }
            Btn { visible: Local.d.downloads.length > 0; text: qsTr("Clear history"); kind: "fill"; onClicked: Local.d.downloads = [] }
        } }
        Component { id: options; PageScroll {
            Group { title: qsTr("Options")
                Rowi { label: qsTr("Downloads at the same time"); Choice { options: [[1, "1"], [2, "2"], [3, "3"], [5, "5"], [8, "8"]]; value: Config.d.downloadsAtOnce; onPicked: v => Config.d.downloadsAtOnce = v } }
                Rowi { label: qsTr("Save to"); note: Config.d.downloadDir || "~/Downloads"; Btn { text: qsTr("Change"); kind: "fill"; onClicked: od.running = true } Process { id: od; command: ["/usr/lib/sputnik/pick-file", "folder"]; stdout: StdioCollector { onStreamFinished: if (text.trim()) Config.d.downloadDir = text.trim() } } }
                Rowi { label: qsTr("Downloaded programs never start by themselves"); note: qsTr("Files are saved without permission to run") } }
        } }
    }
}
