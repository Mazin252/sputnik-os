pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

// Performance profile: full | balanced | ultra | safe.
// The recommendation is made once per session from what the hardware reports (lib/sputnik/hw-profile), so it never flips back
// and forth with the load. Without a graphics processor blur costs ~250 ms per frame, so Full and Balanced are not offered there.
Singleton {
    id: root
    readonly property bool safeBoot: Quickshell.env("SPUTNIK_SAFE_GRAPHICS") === "1"
    property bool software: safeBoot || Quickshell.env("SPUTNIK_SOFTWARE") === "1" || Quickshell.env("LIBGL_ALWAYS_SOFTWARE") === "1"
    property string renderer: ""
    property string virt: ""
    property int memMB: 0
    property int cores: 0
    property bool known: false
    property string recommended: software ? "ultra" : "balanced"
    property string why: ""
    readonly property string wanted: Config.d.profile === "lite" ? "ultra" : Config.d.profile
    // Game Mode: until it is switched off or the session ends. No blur, no animations, no banners, full power.
    property bool game: false
    property int powerBefore: -1
    onGameChanged: { if (game) { powerBefore = Net.powerProfile; if (Net.hasPerformance) Net.setPower(PowerProfile.Performance) } else if (powerBefore >= 0) { Net.setPower(powerBefore); powerBefore = -1 } }
    readonly property string profile: game && !safeBoot ? "ultra" : base
    readonly property bool basePlain: base === "ultra" || base === "safe"
    readonly property string base: safeBoot ? "safe" : wanted === "auto" ? recommended : software && (wanted === "full" || wanted === "balanced") ? "ultra" : wanted
    readonly property var names: ({ full: qsTr("Full Glass"), balanced: qsTr("Balanced"), ultra: qsTr("Ultra Lite"), safe: qsTr("Safe Graphics") })
    readonly property bool plain: profile === "ultra" || profile === "safe"       // no blur, little motion
    readonly property bool limited: software
    readonly property int blurPasses: plain ? 0 : ({ low: 1, medium: 2, high: 3 })[Config.d.blurQuality] ?? (profile === "full" ? 3 : 2)

    // Freeze Behind: the desktop shell stops its own clocks and meters while nobody can see them.
    property bool desktopShell: false                  // set by shell.qml; application windows never freeze themselves
    readonly property bool frozen: desktopShell && Config.d.freezeBehind && (Hypr.fullscreen || game || LockState.locked)

    Process {
        running: true
        command: ["/usr/lib/sputnik/hw-profile"]
        stdout: StdioCollector { onStreamFinished: {
            const f = {}; for (const l of text.trim().split("\n")) { const i = l.indexOf("="); if (i > 0) f[l.slice(0, i)] = l.slice(i + 1) }
            root.renderer = f.renderer ?? ""; root.virt = f.virt ?? ""; root.memMB = parseInt(f.mem) || 0; root.cores = parseInt(f.cores) || 0
            if (f.software === "1") root.software = true
            if (f.recommended) root.recommended = f.recommended
            root.why = f.why ?? ""; root.known = true
        } }
    }
}
