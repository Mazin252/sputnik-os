pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Writes the settings Hyprland needs (blur, rounding, motion...) to ~/.config/sputnik/hypr.lua and reloads it when they change.
Singleton {
    id: root
    property bool enabled: false
    readonly property string lua: {
        const d = Config.d, hex = (c, a) => { const s = c.toString(); return "rgba(" + (s.length > 7 ? s.slice(3) : s.slice(1)) + a + ")" }
        const b = v => v ? "true" : "false"
        return `-- Written by Sputnik Personalization. Put your own settings in ~/.config/hypr/hyprland.lua instead.\nreturn {\n  profile = "${Perf.profile}", motion = ${d.reduceMotion || Perf.game ? 0 : d.motion}, bounce = ${d.bounce}, rounding = ${d.rounding}, blur_size = ${Math.round(d.blur)},\n  border_size = ${d.borderSize}, shadows = ${b(d.shadows)}, shadow_strength = ${(d.shadowStrength * (Theme.dark ? 1 : 0.4)).toFixed(2)}, tiling = ${b(d.tiling)}, edge_snap = ${b(d.edgeSnap)}, max_full = ${b(d.maxFull)}, remember = ${b(d.rememberWindows)}, cursor_size = ${d.cursorSize}, kb_layout = "${d.kbLayout}", kb_options = "${d.kbLayout.includes(",") ? d.kbSwitch : ""}",\n  blur_passes = ${Perf.blurPasses}, workspaces = ${d.workspaces}, xwayland = ${b(d.xwayland === "on" || (d.xwayland === "auto" && !Perf.basePlain))},\n` + (d.displayScale > 0 ? `  scale = ${d.displayScale},\n` : "") + `  keys = { ${Object.keys(d.keys).sort().map(k => `["${k.replace(/[^a-z0-9]/g, "")}"] = "${String(d.keys[k]).replace(/["\\\n]/g, "")}"`).join(", ")} },\n` + "}\n"
    }
    property string written: ""
    onLuaChanged: apply.restart()
    onEnabledChanged: { apply.restart(); gtkTimer.restart() }
    Timer {
        id: apply; interval: 600
        onTriggered: {
            if (!root.enabled || root.lua === root.written) return
            const same = out.text() === root.lua
            root.written = root.lua
            if (same) return
            out.setText(root.lua); reload.restart()
        }
    }
    Timer { id: reload; interval: 200; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }
    FileView { id: out; path: Config.dir + "/hypr.lua"; blockLoading: true; printErrors: false }

    // ---- GTK programs follow the theme too (they pick it up when they are opened next)
    readonly property string gtk: {
        const rgba = (c, a) => `rgba(${Math.round(c.r * 255)}, ${Math.round(c.g * 255)}, ${Math.round(c.b * 255)}, ${a})`
        const s = Qt.color(Theme.surface), e = Qt.color(Theme.elevated), b = Qt.color(Theme.background), solid = Theme.solid, a = Math.min(0.96, Theme.glassOpacity + 0.32).toFixed(2)
        return `@define-color sp_bg ${rgba(s, solid ? 1 : a)};\n@define-color sp_view ${rgba(Theme.dark ? b : s, solid ? 0.6 : 0.34)};\n@define-color sp_head ${rgba(e, 0.46)};\n@define-color sp_side ${rgba(e, 0.32)};\n@define-color sp_menu ${rgba(e, 1)};\n@define-color sp_text ${rgba(Qt.color(Theme.text), 1)};\n@define-color sp_accent ${rgba(Qt.color(Theme.accent), 1)};\n`
    }
    onGtkChanged: gtkTimer.restart()
    Timer { id: gtkTimer; interval: 1200; onTriggered: { if (!root.enabled || gtkOut.text() === root.gtk) return; gtkOut.setText(root.gtk); Quickshell.execDetached(["sh", "-c", `gsettings set org.gnome.desktop.interface gtk-theme ${Theme.dark ? "adw-gtk3-dark" : "adw-gtk3"}; gsettings set org.gnome.desktop.interface color-scheme ${Theme.dark ? "prefer-dark" : "prefer-light"}`]) } }
    FileView { id: gtkOut; path: Config.home + "/.config/gtk-3.0/colors.css"; blockLoading: true; printErrors: false }
}
