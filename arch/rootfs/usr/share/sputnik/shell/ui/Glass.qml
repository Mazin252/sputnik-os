import QtQuick
import qs.common

// The Orbit Glass surface: deep blue translucent fill (the compositor blurs what is behind it), a soft light from the top and a
// hairline edge. Plain rectangles only: no shader, no layer, so it costs next to nothing to draw.
Rectangle {
    id: root
    property real strength: 1          // multiplies the fill opacity
    property bool flat: false          // inner cards: no own light
    property bool strongLine: false
    property real own: 1               // the user's opacity for this kind of surface (Config.d.opDock ...)
    property bool bare: false          // keeps its place but draws nothing
    readonly property real a: bare ? 0 : own === 1 ? Math.min(1, Theme.glassOpacity * strength) : Theme.part(strength, own)
    radius: Theme.radius
    border.width: 1
    border.color: bare ? "transparent" : strongLine ? Theme.lineStrong : Theme.line
    gradient: Gradient {
        GradientStop { position: 0; color: Theme.alpha(Qt.lighter(Theme.elevated, root.flat ? 1 : Theme.dark ? 1.16 : 1), root.a) }
        GradientStop { position: 0.42; color: Theme.alpha(Theme.surface, root.a) }
        GradientStop { position: 1; color: Theme.alpha(Qt.darker(Theme.surface, Theme.dark ? 1.35 : 1.03), Math.min(1, root.a * 1.08)) }
    }
    // light catching the top edge
    Rectangle {
        visible: !root.flat && !root.bare
        x: root.radius * 0.8; width: root.width - 2 * x; height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, Theme.dark ? 0.42 : 0.9) }
            GradientStop { position: 1; color: "transparent" }
        }
    }
}
