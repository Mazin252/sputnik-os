import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    property var host
    readonly property string style: host ? host.cfg("style", "dark") : "dark"
    readonly property bool sec: (host ? host.cfg("seconds", Perf.profile === "full") : false) && !Perf.plain
    onSecChanged: Time.wantSeconds = sec
    Component.onCompleted: Time.wantSeconds = sec
    readonly property date n: Time.now
    readonly property real r: Math.min(width, height) / 2 - 18
    function menuItems() { return [
        { text: qsTr("Dark dial"), icon: "dark_mode", on: style === "dark", run: () => host.setCfg("style", "dark") },
        { text: qsTr("Glass dial"), icon: "blur_on", on: style === "glass", run: () => host.setCfg("style", "glass") },
        { text: qsTr("Numerals"), icon: "schedule", on: style === "numerals", run: () => host.setCfg("style", "numerals") },
        { text: qsTr("Second hand"), icon: "timer", on: sec, run: () => host.setCfg("seconds", !sec) } ] }
    Item {
        anchors.centerIn: parent
        width: root.r * 2; height: width
        Rectangle { visible: root.style === "dark"; anchors.fill: parent; radius: width / 2; color: "#e60a1526"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.10) }
        Repeater {
            model: 60
            Item {
                required property int index
                visible: index % 5 === 0 || !Perf.plain
                anchors.centerIn: parent; width: 2; height: parent.height; rotation: index * 6
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 7; width: index % 5 === 0 ? 2.6 : 1.2; height: index % 5 === 0 ? 10 : 5; radius: 1; antialiasing: true; color: root.style === "dark" ? "#fff" : Theme.text; opacity: index % 5 === 0 ? 0.95 : 0.4 }
            }
        }
        Repeater {
            model: root.style === "numerals" ? [12, 3, 6, 9] : []
            T { required property var modelData; readonly property real a: modelData / 12 * 2 * Math.PI; text: modelData; size: 19; weight: 600
                x: root.r + Math.sin(a) * (root.r - 30) - width / 2; y: root.r - Math.cos(a) * (root.r - 30) - height / 2 }
        }
        component Hand: Rectangle {
            property real turn; property real len
            x: root.r - width / 2; y: root.r - len; height: len + 12; radius: width / 2; antialiasing: true
            transform: Rotation { origin.x: width / 2; origin.y: len; angle: turn }
        }
        Hand { width: 4; len: root.r * 0.52; color: root.style === "dark" ? "#f4f6fa" : Theme.text; turn: (root.n.getHours() % 12 + root.n.getMinutes() / 60) * 30 }
        Hand { width: 3; len: root.r * 0.78; color: root.style === "dark" ? "#f4f6fa" : Theme.text; turn: root.n.getMinutes() * 6 + (root.sec ? root.n.getSeconds() / 10 : 0) }
        Hand {
            visible: root.sec; width: 1.6; len: root.r * 0.84; color: Theme.brand
            property real turns: 0
            property int last: 0
            readonly property int s: root.n.getSeconds()
            onSChanged: { if (s < last) turns++; last = s }
            turn: (turns * 60 + s) * 6
            // a quartz tick (one frame a second) keeps an idle desktop idle
        }
        Rectangle { anchors.centerIn: parent; width: 9; height: 9; radius: 5; color: Theme.brand; Rectangle { anchors.centerIn: parent; width: 3; height: 3; radius: 2; color: "#fff" } }
    }
}
