import QtQuick
import qs.common

Rectangle {
    id: root
    property var n
    property bool inCenter: false
    // "image" is often just the app icon again; a themed icon is sharper
    readonly property string iconName: n?.icon || ((n?.image ?? "").startsWith("image://icon/") ? n.image.slice(13).split("?")[0] : "")
    readonly property string picture: (n?.image ?? "").startsWith("image://icon/") ? "" : (n?.image ?? "")
    height: Math.max(78, body.implicitHeight + 28)
    radius: 16
    color: inCenter ? Theme.fill : "transparent"
    border.width: inCenter ? 1 : 0; border.color: n?.urgent ? Theme.error : Theme.line
    Item {
        id: pic
        anchors.left: parent.left; anchors.leftMargin: 16; y: 16; width: 44; height: 44
        Round { anchors.fill: parent; visible: root.picture !== ""; source: root.picture; radius: 12 }
        AppIcon { anchors.fill: parent; visible: root.picture === "" && root.iconName !== ""; name: root.iconName; size: 44 }
        Icon { anchors.centerIn: parent; visible: root.picture === "" && root.iconName === ""; name: "notifications"; size: 28 }
    }
    Column {
        id: body
        anchors { left: pic.right; leftMargin: 14; right: parent.right; rightMargin: 40; top: parent.top; topMargin: 13 }
        spacing: 3
        Row { spacing: 8; T { text: root.n?.app ?? ""; size: 11; weight: 600; dim: true } T { text: root.n ? Notifs.ago(root.n.time) : ""; size: 11; dim: true } }
        T { width: parent.width; text: root.n?.title ?? ""; size: 14; weight: 620; wrapMode: Text.Wrap; maximumLineCount: 2 }
        T { width: parent.width; visible: text !== ""; text: root.n?.body ?? ""; size: 13; dim: true; wrapMode: Text.Wrap; maximumLineCount: root.inCenter ? 6 : 3; textFormat: Text.StyledText; onLinkActivated: l => Apps.run(["xdg-open", l]) }
        Row { spacing: 6; topPadding: 5; visible: rep.count > 0
            Repeater { id: rep; model: root.n && Notifs.live(root.n) ? (root.n.actions ?? []).filter(a => a.identifier !== "default" && a.text) : []
                Btn { required property var modelData; size: 30; kind: "fill"; text: modelData.text; onClicked: Notifs.act(root.n, modelData) } } }
    }
    Tap { z: -1; anchors.fill: parent; onClicked: { const d = Notifs.live(root.n) ? root.n.actions.find(a => a.identifier === "default") : null; if (d) Notifs.act(root.n, d); else Notifs.hide(root.n) } }
    Btn { anchors { right: parent.right; top: parent.top; margins: 8 } size: 26; round: true; icon: "close"; tint: Theme.text2; onClicked: Notifs.dismiss(root.n) }
}
