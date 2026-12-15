import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    Component.onCompleted: Downloads.watchers++
    Component.onDestruction: Downloads.watchers--
    Row { anchors.left: parent.left; anchors.leftMargin: 18; y: 14; spacing: 9; Icon { name: "download"; size: 19; anchors.verticalCenter: parent.verticalCenter } T { text: qsTr("Downloads"); size: 16; weight: 620 } }
    Btn { anchors { right: parent.right; top: parent.top; margins: 10 } size: 28; icon: "open_in_new"; tint: Theme.text2; onClicked: Actions.app("downloads") }
    ListView {
        id: lv
        anchors { fill: parent; topMargin: 48; leftMargin: 16; rightMargin: 12; bottomMargin: 10 }
        clip: true; spacing: 8; model: Downloads.list.slice(0, 8)
        delegate: Item {
            required property var modelData
            width: lv.width; height: 46
            T { width: parent.width - 76; text: modelData.name; size: 13; weight: 560 }
            T { y: 18; text: modelData.line; size: 11; dim: true }
            Meter { y: 37; width: parent.width - 76; height: 4; value: modelData.progress; tone: modelData.status === "error" ? Theme.error : modelData.status === "complete" ? Theme.success : Theme.accent }
            Row { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                Btn { size: 30; visible: modelData.status === "active" || modelData.status === "paused"; icon: modelData.status === "paused" ? "play_arrow" : "pause"; onClicked: Downloads.toggle(modelData) }
                Btn { size: 30; icon: "close"; onClicked: Downloads.remove(modelData) } }
        }
    }
    T { visible: !Downloads.list.length; anchors.centerIn: lv; text: qsTr("No downloads"); size: 13; dim: true }
}
