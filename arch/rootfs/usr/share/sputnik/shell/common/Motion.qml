pragma Singleton
import Quickshell
import QtQuick

// One motion language. Durations in ms (0.6 targets), scaled by the user's animation setting. Compositor timings: hypr/sputnik.lua
Singleton {
    readonly property bool on: Config.d.motion > 0 && !Config.d.reduceMotion && !Perf.game && Perf.profile !== "safe" && !Perf.software
    readonly property real k: on ? (Perf.plain ? 0.75 : 1) / Config.d.motion : 0
    readonly property int hover: 110 * k
    readonly property int press: 90 * k
    readonly property int popupIn: 180 * k
    readonly property int popupOut: 140 * k
    readonly property int widget: 190 * k
    readonly property int notify: 260 * k
    readonly property int page: 200 * k
    readonly property int theme: 320 * k
    readonly property int slow: 380 * k
    readonly property var arrive: [0.16, 1, 0.3, 1, 1, 1]          // fast start, long settle
    readonly property var leave: [0.4, 0, 0.7, 0.2, 1, 1]
    readonly property var soft: [0.33, 0, 0.2, 1, 1, 1]
    // a hint of overshoot, like the compositor's springs; calm when the user wants it calm
    readonly property var spring: { const b = Perf.plain ? 0 : Config.d.bounce; return [0.30, 1 + 0.42 * b, 0.42, 1, 1, 1] }
}
