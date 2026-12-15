pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Files opened lately, from the list every GTK program keeps (~/.local/share/recently-used.xbel). Read when the search opens.
Singleton {
    id: root
    property var list: []
    function load() { f.reload(); parse(f.text()) }
    FileView {
        id: f
        path: Config.home + "/.local/share/recently-used.xbel"
        preload: false; blockLoading: true; printErrors: false
    }
    function parse(t) {
            const r = [], re = /<bookmark href="file:\/\/([^"]+)"[^>]*?modified="([^"]+)"/g; let m      // (this JavaScript has no matchAll)
            while ((m = re.exec(t ?? ""))) {
                let p = m[1].replace(/&amp;/g, "&").replace(/&apos;/g, "'").replace(/&quot;/g, '"'); try { p = decodeURIComponent(p) } catch (e) {}
                if (p.startsWith("/")) r.push({ p: p, t: m[2] })
            }
            root.list = r.sort((a, b) => a.t < b.t ? 1 : -1).slice(0, 60).map(x => x.p)
    }
}
