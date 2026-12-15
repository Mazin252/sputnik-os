pragma Singleton
import Quickshell
import QtQuick
// Windows that may be clicked without dismissing an open popup (bar and dock toggle the popups themselves).
Singleton { property var friends: [] ; function add(w) { friends = [...friends, w] } function remove(w) { friends = friends.filter(x => x !== w) } }
