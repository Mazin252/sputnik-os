pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// The only notification daemon of the session (org.freedesktop.Notifications).
Singleton {
    id: root
    property var history: []              // newest first
    property var toasts: []
    readonly property int unread: history.filter(n => !n.read).length
    function live(n) { return n.notif && n.notif.tracked }
    NotificationServer {
        keepOnReload: false
        bodySupported: true; bodyMarkupSupported: true; actionsSupported: true; imageSupported: true; persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            // the same text again within a few seconds: some programs send it twice
            const twin = root.history.find(x => x.id !== n.id && x.app === (n.appName || qsTr("System")) && x.title === n.summary && x.body === n.body && Date.now() - x.time < 4000)
            if (twin) { n.dismiss(); return }
            const e = { key: Date.now() + ":" + n.id, id: n.id, app: n.appName || qsTr("System"), icon: n.appIcon || n.desktopEntry, image: n.image, title: n.summary, body: n.body, time: new Date(), urgent: n.urgency === NotificationUrgency.Critical, actions: n.actions, notif: n, read: false }
            root.history = [e, ...root.history.filter(x => x.id !== n.id)].slice(0, 60)
            if (!Config.d.notifyApps.includes(e.app)) Config.d.notifyApps = [...Config.d.notifyApps, e.app].slice(-40)
            const quiet = Config.d.dnd || Perf.game || Config.d.mutedApps.includes(e.app) || (Config.d.quietFullscreen && Hypr.fullscreen)
            if (!quiet || e.urgent) {
                root.toasts = [e, ...root.toasts.filter(x => x.id !== n.id)].slice(0, 4)
                if (!Config.d.silentApps.includes(e.app) && !(n.hints ?? {})["suppress-sound"]) root.ring()
            }
            n.closed.connect(() => { root.toasts = root.toasts.filter(x => x.key !== e.key); e.notif = null })
        }
    }
    // one sound for a burst of notifications
    function ring(name) { const s = name ?? Config.d.notifySound; if (!s || (!name && calm.running)) return; calm.restart(); Quickshell.execDetached(["pw-play", "--volume", String(Config.d.notifyVolume), Quickshell.shellPath("../sounds/" + s + ".wav")]) }
    Timer { id: calm; interval: 1500 }
    // newest first, one group for each program: [{ app, list }]
    readonly property var groups: { const r = []; for (const n of history) { const g = r.find(x => x.app === n.app); if (g) g.list.push(n); else r.push({ app: n.app, list: [n] }) } return r }
    function clearApp(app) { for (const e of history.filter(x => x.app === app)) dismiss(e) }
    function dismiss(e) { toasts = toasts.filter(x => x.key !== e.key); history = history.filter(x => x.key !== e.key); if (live(e)) e.notif.dismiss() }
    function hide(e) { toasts = toasts.filter(x => x.key !== e.key) }
    function clear() { const h = history; history = []; toasts = []; for (const e of h) if (live(e)) e.notif.dismiss() }
    function readAll() { if (unread) history = history.map(n => Object.assign({}, n, { read: true })) }
    function act(e, a) { a.invoke(); hide(e) }
    function ago(t) { const s = (Time.now - t) / 1000; return s < 60 ? qsTr("now") : s < 3600 ? qsTr("%1 min").arg(Math.floor(s / 60)) : s < 86400 ? qsTr("%1 h").arg(Math.floor(s / 3600)) : Time.fmt(t, "d MMM") }
}
