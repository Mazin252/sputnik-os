import QtQuick
import qs.common

// Button: icon and/or label. kind: plain | fill | accent | danger
Rectangle {
    id: root
    property string icon: ""
    property string text: ""
    property string kind: "plain"
    property real size: 34
    property real iconSize: size * 0.53
    property bool checked: false
    property bool round: false
    property string tip: ""
    property alias hot: tap.hot
    property color tint: kind === "accent" || checked ? Theme.accentInk : kind === "danger" ? (tap.hot ? "#ffffff" : Theme.error) : Theme.text
    signal clicked()
    signal secondary()
    implicitHeight: size
    implicitWidth: text ? row.implicitWidth + size * 0.85 : size
    radius: round ? height / 2 : Math.min(12, height * 0.32)
    opacity: enabled ? 1 : 0.38
    color: kind === "accent" || checked ? (tap.pressed ? Qt.darker(Theme.accent, 1.15) : tap.hot ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
         : kind === "danger" && tap.hot ? Theme.error : tap.pressed ? Theme.press : tap.hot ? Theme.hover : kind === "fill" ? Theme.fill : "transparent"
    scale: tap.pressed ? 0.94 : 1
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : kind === "fill" ? 1 : 0
    border.color: activeFocus ? Theme.accent : Theme.line
    Behavior on color { ColorAnimation { duration: Motion.hover } }
    Behavior on scale { NumberAnimation { duration: Motion.press; easing.type: Easing.OutCubic } }
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Icon { visible: root.icon !== ""; name: root.icon; size: root.iconSize; color: root.tint; anchors.verticalCenter: parent.verticalCenter }
        T { visible: root.text !== ""; text: root.text; size: Math.max(12, Math.min(14, root.size * 0.38)); weight: 550; color: root.tint; anchors.verticalCenter: parent.verticalCenter }
    }
    Tap {
        id: tap
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? root.secondary() : root.clicked()
    }
}
