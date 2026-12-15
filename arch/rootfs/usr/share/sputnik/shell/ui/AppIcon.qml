import QtQuick
import qs.common

// Application icon by icon name or path, crisp at any size.
Image {
    property string name: ""
    property real size: 32
    width: size; height: size
    source: Apps.iconFor(name)
    sourceSize: Qt.size(size * 2, size * 2)
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    mipmap: true
    smooth: true
}
