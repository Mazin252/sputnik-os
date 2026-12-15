import QtQuick
import qs.common
import qs.ui

Item {
    id: root
    Row { anchors.left: parent.left; anchors.leftMargin: 18; y: 14; spacing: 9; Icon { name: "edit"; size: 18; anchors.verticalCenter: parent.verticalCenter } T { text: qsTr("Quick notes"); size: 16; weight: 620 } }
    Btn { anchors { right: parent.right; top: parent.top; margins: 10 } size: 28; icon: "push_pin"; tint: Local.d.notesPinned ? Theme.accent : Theme.text2; onClicked: Local.d.notesPinned = !Local.d.notesPinned }
    Flickable {
        id: fl
        anchors { fill: parent; topMargin: 48; leftMargin: 18; rightMargin: 14; bottomMargin: 14 }
        contentHeight: ed.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        TextEdit {
            id: ed
            width: fl.width; height: Math.max(implicitHeight, fl.height)
            text: Local.d.notes
            readOnly: Local.d.notesPinned
            color: Theme.text; selectionColor: Theme.selection; font.family: Theme.font; font.pixelSize: 14; wrapMode: TextEdit.Wrap; selectByMouse: true
            onTextChanged: if (activeFocus) keep.restart()
            onCursorRectangleChanged: { if (cursorRectangle.y < fl.contentY) fl.contentY = cursorRectangle.y; else if (cursorRectangle.y + cursorRectangle.height > fl.contentY + fl.height) fl.contentY = cursorRectangle.y + cursorRectangle.height - fl.height }
            Timer { id: keep; interval: 700; onTriggered: Local.d.notes = ed.text }
            T { visible: !ed.text && !ed.activeFocus; text: qsTr("Click to write…"); size: 14; dim: true }
        }
    }
}
