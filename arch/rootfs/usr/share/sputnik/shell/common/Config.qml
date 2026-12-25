pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// All user settings. Stored as JSON in ~/.config/sputnik/settings.json and shared live by the shell and every Sputnik app.
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config") + "/sputnik"
    readonly property string dataDir: (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share") + "/sputnik"
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/sputnik"
    property alias d: adapter
    property bool ready: false

    FileView {
        path: root.dir + "/settings.json"
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: save.restart()
        onLoaded: root.ready = true
        onLoadFailed: root.ready = true
        id: file
        JsonAdapter {
            id: adapter
            // look
            property string theme: "lunar-blue"
            property string wallpaper: "/usr/share/wallpapers/sputnik/lunar-lake.jpg"
            property bool adaptive: true          // Chromatic Engine: tint surfaces from the wallpaper
            property real colorIntensity: 0.55
            property var lockedColors: ({})       // e.g. {"accent": "#e5384f"}: never overridden by the engine
            property string accent: ""            // manual accent, "" = theme accent
            property real glass: 1.0              // multiplies the theme's glass opacity
            property real blur: 8
            property string mode: "theme"         // theme | light | dark | auto (light by day)
            property real opWindow: 1.0           // opacity of each kind of surface, on top of `glass`
            property real opPopup: 1.0
            property real opDock: 1.0
            property real opBar: 1.0
            property real tint: 0                 // 0..1: accent colour mixed into the glass
            property real shadowStrength: 1.0
            property int fontWeight: 0            // added to every weight: -80 light ... 120 bold
            property string fontMono: "JetBrains Mono"
            property bool shadows: true
            property int borderSize: 1
            property int rounding: 18
            property string font: "Inter"
            property string fontArabic: "Noto Sans Arabic"
            property real fontScale: 1.0
            property string iconTheme: "Sputnik"
            property int cursorSize: 24
            property real displayScale: 0         // 0 = automatic
            property string kbLayout: "us,ara"            // Alt + Shift switches (kbSwitch)
            property string kbSwitch: "grp:alt_shift_toggle"
            // motion and performance
            property real motion: 1.0             // 0 = off, 0.75 relaxed, 1 normal, 1.5 fast
            property bool reduceMotion: false
            property real bounce: 1.0             // springs: 0 = calm, 1 = a hint of overshoot
            property string profile: "auto"       // auto | full | balanced | ultra | safe
            property string blurQuality: ""       // "" = from the profile | low | medium | high
            property bool freezeBehind: true
            property string xwayland: "auto"      // auto = off in Ultra Lite and Safe Graphics
            property bool tiling: false
            property bool edgeSnap: true          // windows dragged to an edge of the screen fill that part
            property bool maxFull: true           // a maximised window gets the whole screen; bar and dock wait at the edges
            property bool rememberWindows: true   // programs open where and as large as they were closed
            property var keys: ({})               // changed shortcuts: { id: "SUPER + X" }, "" = off (hypr/keys.lua has the list)
            // clipboard history (lib/sputnik/clip)
            property bool clipHistory: true
            property bool clipKeep: false         // keep it after signing out
            property bool clipImages: true
            property int clipLimit: 100
            // microphone and recording
            property bool micClean: true          // noise removal (sputnik-mic.service)
            property bool recSound: true          // what the programs play
            property bool recMic: false
            // updates of Sputnik itself
            property bool storeDock: true         // programs from the App Store go onto the dock
            property bool updateCheck: true
            property string updateSeen: ""        // version the user was told about
            property bool nvidiaAsked: false      // the offer for an NVIDIA card is made once
            property real updateAsked: 0
            // bar
            property bool barWorkspaces: true
            property bool barTitle: true
            property bool barStats: false
            property bool barWeather: true
            property bool barTray: true
            property bool clock24: true
            property bool barSeconds: false
            property int barHeight: 38
            property string barDate: "ddd, d MMM" // "" = time only
            property bool barBattery: true        // the percentage next to the battery
            // wallpaper
            property string wallMode: "fixed"     // fixed | rotate | daynight
            property int wallMinutes: 60
            property string wallNight: "/usr/share/wallpapers/sputnik/midnight.jpg"
            property string wallDay: ""
            // dock
            property string dockEdge: "bottom"
            property int dockIcon: 46
            property bool dockAutohide: false
            property bool dockMagnify: true
            property real dockZoom: 1.18          // size of the icon under the pointer
            property int dockGap: 8
            property bool dockGlass: true
            property string dockDots: "dots"      // dots | line | none
            property var dockApps: ["thunar", "firefox", "xfce4-terminal", "org.xfce.mousepad", "sputnik-mission", "org.xfce.ristretto", "mpv", "sputnik-downloads", "sputnik-software", "sputnik-settings"]
            // launcher
            property var favorites: ["firefox", "thunar", "xfce4-terminal", "sputnik-settings", "sputnik-mission"]
            property var recents: []
            property var shortcuts: []            // [{name, command}]
            property var bookmarks: []            // [{name, path}]
            // desktop
            property bool deskShow: true          // icons on the desktop: programs, and the files of the Desktop folder
            property bool deskFiles: true
            property int deskSize: 52
            property var deskApps: []             // desktop ids
            property var deskPlaces: ({})         // { "app:firefox": [column, row], "file:notes.txt": [...] }; the others find a free place
            property bool showWidgets: true
            property bool branding: true
            property real widgetOpacity: 1.0
            property bool snapWidgets: true
            property var widgets: []
            property int widgetsVersion: 0
            property bool widgetsPerWs: false     // a layout for each workspace
            property var wsWidgets: ({})          // { "2": [widgets] }
            property bool widgetsLocked: false    // cannot be moved or removed
            // notifications
            property bool dnd: false
            property string notifyCorner: "top-right"
            property var mutedApps: []            // no banners from these
            property var silentApps: []           // banners without a sound
            property var notifyApps: []           // programs that have sent something, for the settings page
            property string notifySound: "orbit"  // orbit | glass | beep | "" = none
            property real notifyVolume: 0.6
            property bool quietFullscreen: true   // no banners over a full screen program
            // search
            property bool searchFiles: true
            property bool searchFolders: true
            property bool searchRecent: true
            property bool searchClipboard: true
            property bool searchHidden: false
            property var searchPlaces: []         // [] = the home folder
            // workspaces and launchpad
            property int workspaces: 4
            property var appFolders: []           // [{ id, name, apps: [desktop ids] }]
            property string appSort: "name"       // name | recent | custom
            property var appOrder: []             // ids (apps and folders) for "custom"
            // weather
            property bool weatherEnabled: false
            property string weatherPlace: ""
            property real weatherLat: 0
            property real weatherLon: 0
            property bool celsius: true
            // lock and idle
            property string lockClock: "stacked"  // stacked | inline | analog
            property bool lockBlur: true
            property string lockWallpaper: ""
            property bool lockNotifications: true
            property bool lockAod: false
            property int idleLock: 10             // minutes, 0 = never
            property int idleScreen: 15
            // misc
            property bool nightLight: false
            property int nightTemp: 4200
            property var workspaceNames: ({})
            property string scene: ""
            property int downloadsAtOnce: 3
            property string downloadDir: ""
            property bool firstRunDone: false
            property string lang: ""              // "" = the language of the system, "en" or "ar"
            property bool arabicDigits: false     // Arabic-Indic digits in dates and times
            property bool largeText: false
            property bool highContrast: false
        }
    }
    Timer { id: save; interval: 250; onTriggered: file.writeAdapter() }
    function flush() { save.stop(); file.writeAdapter() }
    function set(key, value) { adapter[key] = value }
    function toggleIn(key, value) { const a = [...adapter[key]]; const i = a.indexOf(value); if (i < 0) a.push(value); else a.splice(i, 1); adapter[key] = a }
}
