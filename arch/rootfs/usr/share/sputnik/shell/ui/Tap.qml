import QtQuick
import qs.common

// Click area with hover and press state.
MouseArea {
    readonly property bool hot: containsMouse
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton
}
