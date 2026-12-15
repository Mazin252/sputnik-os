import QtQuick
import Quickshell.Io
import qs.common
import qs.ui

// Times in other places. The offsets come from the system's time zone data (once an hour: summer time), the rest is arithmetic.
Item {
    id: root
    property var host
    readonly property var places: [["Asia/Bahrain", qsTr("Manama")], ["Asia/Riyadh", qsTr("Riyadh")], ["Asia/Dubai", qsTr("Dubai")], ["Africa/Cairo", qsTr("Cairo")], ["Europe/Istanbul", qsTr("Istanbul")], ["Europe/London", qsTr("London")], ["Europe/Paris", qsTr("Paris")], ["Europe/Moscow", qsTr("Moscow")], ["America/New_York", qsTr("New York")], ["America/Los_Angeles", qsTr("Los Angeles")], ["Asia/Kolkata", qsTr("Delhi")], ["Asia/Shanghai", qsTr("Beijing")], ["Asia/Tokyo", qsTr("Tokyo")], ["Australia/Sydney", qsTr("Sydney")]]
    readonly property var zones: host ? host.cfg("zones", ["Europe/London", "America/New_York", "Asia/Tokyo"]) : ["Europe/London", "America/New_York", "Asia/Tokyo"]
    property var offsets: ({})                 // zone -> minutes from UTC
    function menuItems() { return places.map(p => ({ text: p[1], icon: "public", on: zones.includes(p[0]), run: () => { const z = zones.includes(p[0]) ? zones.filter(x => x !== p[0]) : [...zones, p[0]].slice(-4); if (z.length) host.setCfg("zones", z) } })) }
    Process { id: ask; command: ["sh", "-c", "for z; do echo \"$z $(TZ=$z date +%z)\"; done", "sh", ...root.places.map(p => p[0])]
        stdout: StdioCollector { onStreamFinished: { const r = {}; for (const l of text.trim().split("\n")) { const m = /^(\S+) ([+-])(\d\d)(\d\d)$/.exec(l); if (m) r[m[1]] = (m[2] === "-" ? -1 : 1) * (+m[3] * 60 + +m[4]) } root.offsets = r } } }
    readonly property int hour: Time.now.getHours()
    onHourChanged: ask.running = true
    Component.onCompleted: ask.running = true
    Row {
        anchors.centerIn: parent
        spacing: (root.width - 40 - root.zones.length * 92) / Math.max(1, root.zones.length)
        Repeater { model: root.zones
            Column { id: c; required property string modelData; spacing: 5; width: 92
                readonly property bool known: modelData in root.offsets
                readonly property date t: new Date(Time.now.getTime() + ((root.offsets[modelData] ?? 0) + Time.now.getTimezoneOffset()) * 60000)
                readonly property int days: Math.round((new Date(t.getFullYear(), t.getMonth(), t.getDate()) - new Date(Time.now.getFullYear(), Time.now.getMonth(), Time.now.getDate())) / 86400000)
                readonly property bool day: t.getHours() >= 7 && t.getHours() < 19
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 78; height: 78; radius: 39; color: c.day ? Qt.rgba(1, 1, 1, Theme.dark ? 0.88 : 0.95) : "#0d1626"; border.width: 1; border.color: Theme.line; visible: c.known
                    readonly property color ink: c.day ? "#1a2740" : "#f2f6ff"
                    Repeater { model: 12; Item { required property int index; anchors.centerIn: parent; width: 2; height: 70; rotation: index * 30; Rectangle { width: 1.6; height: index % 3 ? 3 : 6; radius: 1; color: parent.parent.ink; opacity: 0.6 } } }
                    Item { anchors.centerIn: parent; width: 3; height: 42; rotation: (c.t.getHours() % 12 + c.t.getMinutes() / 60) * 30; Rectangle { width: 3; height: 21; radius: 1.5; color: parent.parent.ink } }
                    Item { anchors.centerIn: parent; width: 2; height: 60; rotation: c.t.getMinutes() * 6; Rectangle { width: 2; height: 30; radius: 1; color: parent.parent.ink } }
                    Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Theme.brand } }
                T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.places.find(p => p[0] === c.modelData)?.[1] ?? c.modelData; size: 13; weight: 600 }
                T { width: parent.width; horizontalAlignment: Text.AlignHCenter; size: 12; dim: true; text: !c.known ? "–" : Time.fmt(c.t, Config.d.clock24 ? "HH:mm" : "h:mm AP") + (c.days > 0 ? "  +1" : c.days < 0 ? "  −1" : "") }
            } }
    }
}
