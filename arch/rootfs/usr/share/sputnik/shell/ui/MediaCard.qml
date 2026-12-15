import QtQuick
import qs.common

Item {
    id: root
    implicitHeight: 240
    readonly property var p: Media.player
    Component.onCompleted: Media.watchers++
    Component.onDestruction: Media.watchers--
    Item {
        anchors { fill: parent; margins: 18 }
        Round { id: art; anchors.left: parent.left; width: 112; height: 104; radius: 14; color: Theme.fill
            source: Media.active && Media.art ? Media.art : Media.active ? "" : "file:///usr/share/wallpapers/sputnik/lunar-lake.jpg"; px: 320
            Icon { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: "album"; size: 46; color: Theme.text2 } }
        Column {
            anchors { left: art.right; leftMargin: 18; right: parent.right; verticalCenter: art.verticalCenter }
            spacing: 3
            Icon { visible: !Media.active; name: "music_note"; size: 22; anchors.left: parent.left }
            T { width: parent.width; text: Media.active ? Media.title : qsTr("Nothing is playing"); size: 17; weight: 620 }
            T { width: parent.width; text: Media.active ? Media.artist : qsTr("Play music or a video"); size: 13.5; dim: true }
            T { width: parent.width; visible: Media.active; text: root.p?.identity ?? ""; size: 11; dim: true; opacity: 0.8 }
        }
        Item {
            id: prog
            anchors { left: parent.left; right: parent.right; top: art.bottom; topMargin: 16 }
            height: 22
            LayoutMirroring.enabled: false
            LayoutMirroring.childrenInherit: true
            visible: (root.p?.lengthSupported ?? false) && (root.p?.positionSupported ?? false) && root.p.length > 0
            Meter { width: parent.width; height: 4; value: root.p ? root.p.position / Math.max(1, root.p.length) : 0 }
            T { y: 8; text: Media.time(root.p?.position); size: 11; dim: true }
            T { y: 8; anchors.right: parent.right; text: Media.time(root.p?.length); size: 11; dim: true }
            MouseArea { anchors.fill: parent; enabled: root.p?.canSeek ?? false; onClicked: m => root.p.position = m.x / width * root.p.length }
        }
        Row {
            LayoutMirroring.enabled: false         // transport buttons keep their order in every language
            LayoutMirroring.childrenInherit: true
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            spacing: 16
            Btn { size: 34; round: true; icon: "shuffle"; enabled: root.p?.shuffleSupported ?? false; tint: root.p?.shuffle ? Theme.accent : Theme.text2; anchors.verticalCenter: parent.verticalCenter; onClicked: root.p.shuffle = !root.p.shuffle }
            Btn { size: 38; round: true; icon: "skip_previous"; iconSize: 26; enabled: root.p?.canGoPrevious ?? false; anchors.verticalCenter: parent.verticalCenter; onClicked: Media.previous() }
            Rectangle { width: 50; height: 50; radius: 25; color: Theme.accent; border.width: 1; border.color: Qt.lighter(Theme.accent, 1.35); opacity: Media.active ? 1 : 0.6; scale: pt.pressed ? 0.92 : pt.hot ? 1.05 : 1; Behavior on scale { NumberAnimation { duration: Motion.hover } }
                Icon { anchors.centerIn: parent; name: Media.playing ? "pause" : "play_arrow"; size: 28; color: Theme.accentInk } Tap { id: pt; enabled: Media.active; anchors.fill: parent; onClicked: Media.toggle() } }
            Btn { size: 38; round: true; icon: "skip_next"; iconSize: 26; enabled: root.p?.canGoNext ?? false; anchors.verticalCenter: parent.verticalCenter; onClicked: Media.next() }
            Btn { size: 34; round: true; icon: Audio.icon; tint: Theme.text2; anchors.verticalCenter: parent.verticalCenter; onClicked: Audio.toggleMute() }
        }
    }
}
