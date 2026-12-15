import QtQuick
import qs.common

// Text field.
Rectangle {
    id: root
    property alias text: input.text
    property alias input: input
    property string hint: ""
    property string icon: ""
    property bool password: false
    property bool canReveal: false     // password only: a button that shows what was typed
    property bool revealed: false
    property real size: 14
    signal accepted(string t)
    signal edited(string t)
    implicitHeight: 38; implicitWidth: 220
    radius: 12
    color: Theme.fill
    border.width: 1
    border.color: input.activeFocus ? Theme.alpha(Theme.accent, 0.9) : Theme.line
    Behavior on border.color { ColorAnimation { duration: Motion.hover } }
    Icon { id: ic; visible: root.icon !== ""; name: root.icon; size: root.size * 1.35; color: Theme.text2; anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter } }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: root.icon ? ic.width + 24 : 14; rightMargin: eye.visible ? 46 : 14 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text; selectionColor: Theme.selection; selectedTextColor: Theme.text
        font.family: Theme.font; font.pixelSize: root.size * Theme.fs
        echoMode: root.password && !root.revealed ? TextInput.Password : TextInput.Normal
        inputMethodHints: root.password ? Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase : Qt.ImhNone
        clip: true; activeFocusOnTab: true; selectByMouse: true
        onAccepted: root.accepted(text)
        onTextEdited: root.edited(text)
        T { anchors.fill: parent; visible: !input.text; text: root.hint; size: root.size; dim: true; opacity: 0.8 }
    }
    Btn { id: eye; visible: root.password && root.canReveal; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } size: 34; round: true
        icon: root.revealed ? "visibility_off" : "visibility"; iconSize: 20; tint: Theme.text2; onClicked: { root.revealed = !root.revealed; input.forceActiveFocus() } }
}
