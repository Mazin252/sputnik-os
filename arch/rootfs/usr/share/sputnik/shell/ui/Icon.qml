import QtQuick
import qs.common

// UI glyph from the Sputnik Symbols font.
Text {
    property string name: ""
    property real size: 18
    // arrows point the other way in right-to-left layouts
    readonly property string shownName: !Lang.rtl ? name : ({ chevron_right: "chevron_left", chevron_left: "chevron_right", arrow_back: "arrow_forward", arrow_forward: "arrow_back" })[name] ?? name
    text: Sym.g(shownName)
    color: Theme.text
    font.family: "Sputnik Symbols"
    font.pixelSize: size
    renderType: Text.NativeRendering
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    width: size; height: size
}
