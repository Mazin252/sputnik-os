pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Orbit Glass tokens. Base palette = selected theme; the Chromatic Engine then tints it from the wallpaper.
// The engine is plain colour maths on a colour-quantised thumbnail: it runs once per wallpaper and the result is cached.
Singleton {
    id: root
    property var rawThemes: []
    readonly property var themes: rawThemes.map(t => Object.assign({}, t, { name: qsTr(t.name) }))
    readonly property var chosen: themes.find(t => t.id === Config.d.theme) ?? themes[0] ?? fallback
    // Light and dark versions of a theme: the light (or dark) house palette with the theme's own accent and character.
    readonly property bool daytime: { const h = Time.now.getHours(); return h >= 7 && h < 18 }
    readonly property var wantDark: ({ light: false, dark: true, auto: !daytime })[Config.d.mode]
    readonly property var base: {
        if (wantDark === undefined || wantDark === chosen.dark) return chosen
        const o = themes.find(t => t.id === (wantDark ? "lunar-blue" : "light-glass")); if (!o) return chosen
        return Object.assign({}, o, { id: chosen.id, name: chosen.name, accent: chosen.accent, wallpaper: chosen.wallpaper })
    }
    readonly property var fallback: ({ id: "lunar-blue", name: "Lunar Blue", dark: true, background: "#071426", surface: "#18334f", elevated: "#244562", accent: "#3f8cff", border: "#6f91b5", text: "#f1f6fc", textSecondary: "#a9bed4", error: "#ff526e", success: "#34c88a", warning: "#f5b942", glassOpacity: 0.56, shadow: 0.55 })
    readonly property bool dark: base.dark
    property var chroma: null        // { h, s, v, accent } measured from the wallpaper
    readonly property real mixAmount: Config.d.adaptive && chroma ? Config.d.colorIntensity : 0

    function tint(hex) {
        let c = Qt.color(hex)
        if (Config.d.tint > 0) { const a = accent, k = Config.d.tint * 0.5, v = Math.max(0.12, c.hsvValue); c = Qt.rgba(c.r + (a.r * v - c.r) * k, c.g + (a.g * v - c.g) * k, c.b + (a.b * v - c.b) * k, 1) }
        if (!mixAmount || !chroma) return c
        const t = Qt.hsva(chroma.h, Math.min(0.75, Math.max(c.hsvSaturation * 0.8, chroma.s * 0.75)), c.hsvValue, 1)
        return Qt.rgba(c.r + (t.r - c.r) * mixAmount, c.g + (t.g - c.g) * mixAmount, c.b + (t.b - c.b) * mixAmount, 1)
    }
    function pick(key, value) { const l = Config.d.lockedColors; return l && l[key] ? Qt.color(l[key]) : value }
    function lum(c) { const f = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b) }
    function contrast(a, b) { const x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05) }
    function inkFor(c) { return contrast(c, Qt.color("#ffffff")) >= 2.6 ? Qt.color("#ffffff") : Qt.color("#0b1424") }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    // text is pushed towards white/black until it is readable on the surface
    function readable(fg, bg, min) { let c = fg; for (let i = 0; i < 8 && contrast(c, bg) < min; i++) c = dark ? Qt.lighter(c, 1.12) : Qt.darker(c, 1.15); return c }

    property color background: pick("background", tint(base.background))
    property color surface: pick("surface", tint(base.surface))
    property color elevated: pick("elevated", tint(base.elevated))
    property color accent: Config.d.accent ? Qt.color(Config.d.accent) : pick("accent", Qt.color(base.accent))
    property color text: readable(Qt.color(base.text), surface, Config.d.highContrast ? 9 : 5)
    property color text2: Config.d.highContrast ? text : readable(Qt.color(base.textSecondary), surface, 3.6)
    readonly property color brand: "#ff3459"          // Sputnik red: the star, the second hand, running apps
    readonly property color accentInk: inkFor(accent)
    readonly property color error: base.error
    readonly property color success: base.success
    readonly property color warning: base.warning
    readonly property color line: dark ? alpha(Qt.color(base.border), Config.d.highContrast ? 0.75 : 0.30) : Qt.rgba(0.1, 0.2, 0.4, 0.16)
    readonly property color lineStrong: dark ? alpha(Qt.lighter(Qt.color(base.border), 1.15), 0.50) : Qt.rgba(1, 1, 1, 0.75)
    readonly property color hover: dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0.05, 0.15, 0.35, 0.07)
    readonly property color press: dark ? Qt.rgba(1, 1, 1, 0.15) : Qt.rgba(0.05, 0.15, 0.35, 0.13)
    readonly property color fill: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0.05, 0.15, 0.35, 0.06)
    readonly property color selection: alpha(accent, 0.62)
    readonly property real glassOpacity: Math.min(0.97, (solid ? (Perf.profile === "safe" ? 0.97 : 0.88) : base.glassOpacity * Config.d.glass + (Config.d.highContrast ? 0.25 : 0)))
    readonly property bool solid: Perf.plain
    readonly property real shadow: base.shadow
    // never so clear that text on it cannot be read
    function part(strength, own) { return Math.max(solid ? 0.8 : 0.22, Math.min(1, glassOpacity * strength * own)) }
    readonly property color glass: alpha(surface, glassOpacity)
    readonly property color glassTop: alpha(Qt.lighter(elevated, dark ? 1.08 : 1.0), glassOpacity)
    readonly property string font: Config.d.font      // Arabic letters come from fontArabic through fontconfig
    readonly property string mono: Config.d.fontMono
    readonly property real fs: Config.d.fontScale * (Config.d.largeText ? 1.18 : 1)
    readonly property int radius: Config.d.rounding

    Behavior on background { ColorAnimation { duration: Motion.theme } }
    Behavior on surface { ColorAnimation { duration: Motion.theme } }
    Behavior on elevated { ColorAnimation { duration: Motion.theme } }
    Behavior on accent { ColorAnimation { duration: Motion.theme } }
    Behavior on text { ColorAnimation { duration: Motion.theme } }
    Behavior on text2 { ColorAnimation { duration: Motion.theme } }

    FileView {
        path: Quickshell.shellPath("../themes/themes.json")
        blockLoading: true
        onLoaded: { try { root.rawThemes = JSON.parse(text()).themes } catch (e) { console.warn("themes.json", e) } }
    }

    // --- Chromatic Engine ---------------------------------------------------------------------------------------
    property var cache: ({})
    readonly property string wall: Config.d.wallpaper
    onWallChanged: lookup()
    function lookup() { if (cache[wall]) { chroma = cache[wall]; quant.source = "" } else if (wall) quant.source = "file://" + wall }
    FileView {
        id: cacheFile
        path: Config.cacheDir + "/chroma.json"
        blockLoading: true
        printErrors: false
        onLoaded: { try { root.cache = JSON.parse(text()) } catch (e) {} root.lookup() }
        onLoadFailed: root.lookup()
    }
    ColorQuantizer {
        id: quant
        depth: 4
        rescaleSize: 96
        onColorsChanged: {
            if (!colors.length || source == "") return
            let hx = 0, hy = 0, w = 0, best = null, bs = -1
            for (const c of colors) {
                const k = c.hsvSaturation * c.hsvValue
                const a = Math.max(0, c.hsvHue) * 2 * Math.PI
                hx += Math.cos(a) * k; hy += Math.sin(a) * k; w += k
                const score = c.hsvSaturation * Math.min(1, c.hsvValue * 1.6)
                if (score > bs) { bs = score; best = c }
            }
            let h = Math.atan2(hy, hx) / (2 * Math.PI); if (h < 0) h += 1
            const s = w / colors.length
            const r = { h: h, s: Math.min(0.8, s * 1.5), accent: Qt.hsva(best.hsvHue, Math.max(0.5, best.hsvSaturation), Math.max(0.85, best.hsvValue), 1).toString() }
            root.chroma = r
            const c2 = Object.assign({}, root.cache); c2[root.wall] = r
            const keys = Object.keys(c2); if (keys.length > 40) delete c2[keys[0]]
            root.cache = c2
            cacheFile.setText(JSON.stringify(c2))
        }
    }
    function apply(id) {
        const t = themes.find(x => x.id === id); if (!t) return
        Config.d.theme = id; Config.d.accent = ""; Config.d.wallpaper = t.wallpaper
    }
}
