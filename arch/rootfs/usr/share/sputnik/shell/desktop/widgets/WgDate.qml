import QtQuick
import qs.common
import qs.ui

Item {
    Icon { name: "event"; size: 18; color: Theme.text2; anchors { right: parent.right; top: parent.top; margins: 16 } }
    Column {
        anchors.centerIn: parent
        spacing: 2
        T { anchors.horizontalCenter: parent.horizontalCenter; text: Time.fmt(Time.now, "dddd"); size: 18; weight: 520 }
        T { anchors.horizontalCenter: parent.horizontalCenter; text: Time.fmt(Time.now, "d"); size: 82; weight: 600; font.letterSpacing: -2; height: 92 }
        T { anchors.horizontalCenter: parent.horizontalCenter; text: Time.fmt(Time.now, "MMMM yyyy"); size: 16; weight: 520 }
    }
    Tap { anchors.fill: parent; onClicked: Panels.toggle("calendar") }
}
