import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// Safe desktop: used only when the Orbit shell keeps failing. It depends on nothing else from Sputnik and says what it is.
ShellRoot {
    PanelWindow {
        anchors { top: true; left: true; right: true }
        implicitHeight: 40
        color: "#101b30"
        component B: Rectangle { property string t; property var run; width: tx.implicitWidth + 24; height: 28; radius: 8; color: m.containsMouse ? "#30486f" : "#1d2f4e"; Text { id: tx; anchors.centerIn: parent; text: parent.t; color: "#eef3fd"; font.pixelSize: 13 } MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: Quickshell.execDetached(parent.run) } }
        Row { anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            B { t: qsTr("Terminal"); run: ["xfce4-terminal"] } B { t: qsTr("Files"); run: ["thunar"] } B { t: "Firefox"; run: ["firefox"] }
            B { t: qsTr("Try the normal desktop again"); run: ["sh", "-c", "systemctl --user reset-failed sputnik-shell; systemctl --user start sputnik-shell && systemctl --user stop sputnik-shell-safe"] }
            B { t: qsTr("Reset desktop settings"); run: ["sh", "-c", "sputnik desktop reset; systemctl --user reset-failed sputnik-shell; systemctl --user start sputnik-shell && systemctl --user stop sputnik-shell-safe"] }
            B { t: qsTr("Restart"); run: ["systemctl", "reboot"] } }
        Text { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: qsTr("Safe desktop. The Orbit shell could not start."); color: "#ffb3bb"; font.pixelSize: 13 }
    }
    PanelWindow { WlrLayershell.layer: WlrLayer.Background; anchors { top: true; bottom: true; left: true; right: true } exclusionMode: ExclusionMode.Ignore; color: "#0a1426" }
}
