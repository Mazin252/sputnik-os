import QtQuick
import qs.common

// Inset card used inside panels and app windows.
Rectangle {
    radius: 14
    color: Theme.fill
    border.width: 1
    border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(1, 1, 1, 0.6)
}
