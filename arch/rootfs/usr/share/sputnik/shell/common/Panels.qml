pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

// Which panel is open. Only one at a time.
Singleton {
    id: root
    property string open: ""
    property string screenName: ""
    property string page: ""                // page the quick settings open on, "" = the first
    readonly property string target: screenName || (Hyprland.focusedMonitor?.name ?? "")
    property bool editing: false            // desktop widget editing
    property var context: null              // { x, y, items } for the context menu
    function toggle(name, screen) { screenName = screen ? screen.name : ""; open = open === name ? "" : name }
    function show(name, screen) { screenName = screen ? screen.name : ""; open = name }
    function showOn(name, screen) { screenName = screen; open = name }
    function close() { open = "" }
}
