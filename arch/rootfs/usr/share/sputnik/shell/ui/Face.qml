import QtQuick
import qs.common
// Profile picture in a circle; the first letter of the name, or the star, while there is none
Item {
    id: root
    property real dim: 46
    property string path: ""
    property string name: ""
    readonly property bool has: pic.status === Image.Ready
    width: dim; height: dim
    Rectangle { visible: !root.has; anchors.fill: parent; radius: width / 2; color: Theme.accent
        Star { visible: root.name === ""; dim: root.dim * 0.52; hi: "#fff"; lo: "#ffdfe3"; anchors.centerIn: parent }
        T { visible: root.name !== ""; anchors.centerIn: parent; text: root.name.charAt(0).toUpperCase(); size: root.dim * 0.44; weight: 650; color: "#ffffff" } }
    Round { id: pic; anchors.fill: parent; radius: width / 2; px: Math.ceil(root.dim * 2); source: root.path ? "file://" + root.path : ""; visible: root.has }
    Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.width: 1; border.color: "#33ffffff" }
}
