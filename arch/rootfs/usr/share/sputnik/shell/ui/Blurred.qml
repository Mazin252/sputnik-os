import QtQuick
import QtQuick.Effects

// Strongly blurred picture, made once from a small copy, so it stays cheap. Qt's software painter has no effects: there a tiny
// copy is scaled up, which looks soft enough.
Item {
    id: root
    property alias source: small.source
    property real strength: 1
    readonly property bool painter: GraphicsInfo.api === GraphicsInfo.Software
    clip: true
    Image { id: small; width: root.painter ? root.width : 480; height: root.painter ? root.height : 480 * root.height / Math.max(1, root.width); fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(root.painter ? 40 : 480, 0); smooth: true; visible: root.painter; layer.enabled: !root.painter }
    Loader { anchors.fill: parent; active: !root.painter; sourceComponent: MultiEffect { source: small; blurEnabled: true; blur: root.strength; blurMax: 28; autoPaddingEnabled: false; saturation: 0.1 } }
}
