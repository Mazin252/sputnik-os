import QtQuick
import qs.common

// Text in the Sputnik type scale.
Text {
    property real size: 13
    property int weight: 450
    property bool dim: false
    color: dim ? Theme.text2 : Theme.text
    font.family: Theme.font
    font.pixelSize: size * Theme.fs
    font.weight: Math.max(100, Math.min(900, weight + Config.d.fontWeight))
    font.hintingPreference: Font.PreferNoHinting
    renderType: Text.QtRendering
    elide: Text.ElideRight
    horizontalAlignment: Text.AlignLeft      // explicit, so that it flips in right-to-left layouts
    verticalAlignment: Text.AlignVCenter
}
