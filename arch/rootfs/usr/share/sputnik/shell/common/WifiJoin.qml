pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick

// Joining a Wi-Fi network. This is the only place that knows which network is being joined and how far it got.
// It keeps the NAME of the network, never a list row or a network object: scans reorder the list and replace those at any moment,
// and up to 0.6.1 the password prompt lived in such a row and vanished while people were typing.
// The password itself is not stored here. It goes from the text field straight to NetworkManager over the system bus.
Singleton {
    id: root
    property string ssid: ""
    property int security: WifiSecurityType.Unknown
    property string phase: ""               // "" | ask | connecting | connected | failed
    property bool dialog: false             // closes only on success or through cancel()
    property string error: ""
    property string screenName: ""
    property int step: 0                    // reported by NetworkManager: 1 starting, 2 authenticating, 3 address, 4 checking
    property bool fresh: false              // no saved settings existed before: they are removed again if joining is given up
    property string dropping: ""
    readonly property var net: ssid ? Net.wifiNamed(ssid, security) : null
    readonly property bool busy: phase === "connecting"
    readonly property bool open: security === WifiSecurityType.Open || security === WifiSecurityType.Owe
    readonly property bool sae: security === WifiSecurityType.Sae
    readonly property bool needsPassword: sae || security === WifiSecurityType.Wpa2Psk || security === WifiSecurityType.WpaPsk
    readonly property bool supported: open || needsPassword
    readonly property string stepText: step >= 4 ? qsTr("Checking the connection…") : step === 3 ? qsTr("Getting an address…") : step === 2 ? qsTr("Checking the password…") : qsTr("Contacting the network…")

    readonly property string noAddress: needsPassword ? qsTr("The password is right, but the network did not give this computer an address.") : qsTr("The network did not give this computer an address.")

    // why a typed password cannot be right, "" when it can. WPA2 allows 8 to 63 plain characters, or 64 hexadecimal digits.
    function problem(t) {
        if (!needsPassword) return ""
        if (!sae && /[^\x20-\x7e]/.test(t)) return qsTr("This network only accepts English letters. Alt + Shift switches the keyboard.")
        if (sae ? t.length < 1 : t.length < 8) return qsTr("The password has at least 8 characters")
        if (!sae && t.length > 63 && !/^[0-9a-fA-F]{64}$/.test(t)) return qsTr("The password is too long")
        return ""
    }
    // the user picked a network in the list
    function start(n, screen) {
        if (!n || n.connected) return
        if (busy) { if (n.name === ssid) { dialog = true; return } abandon() }
        ssid = n.name; security = n.security; error = ""; step = 0; fresh = !n.known; screenName = screen || ""
        if (dropping === ssid) dropping = ""
        if (n.known || open) submit("")
        else { phase = supported ? "ask" : "failed"; dialog = true
            if (!supported) error = qsTr("This network uses a company or an outdated login that cannot be set up here. In the terminal, nmtui can.") }
    }
    function submit(password) {
        if (busy || !ssid) return
        if (password && problem(password)) { error = problem(password); phase = "failed"; return }
        if (!net) return fail(qsTr("This network is out of reach right now. Move closer and try again."))
        error = ""; step = 1; phase = "connecting"; guard.restart()
        if (password) net.connectWithPsk(password); else net.connect()
    }
    function cancel() { const s = screenName; abandon(); reset(); Panels.page = "wifi"; Panels.showOn("quicksettings", s) }
    // stop an attempt. NetworkManager may still be saving the new network at this moment, so the clean-up also runs a little later
    function abandon() {
        if (busy && net) net.disconnect()
        if (fresh) { dropping = ssid; drop(); sweep.restart() }
        guard.stop(); phase = ""
    }
    function drop() { const n = dropping ? Net.wifiNamed(dropping, -1) : null; if (n && n.known) n.forget() }
    function reset() { guard.stop(); done.stop(); dialog = false; phase = ""; ssid = ""; error = ""; step = 0; fresh = false }
    function fail(text) { guard.stop(); error = text; phase = "failed"; if (!dialog && Panels.open === "quicksettings") Panels.close(); dialog = true }
    function finish() { if (!busy) return; guard.stop(); step = 4; phase = "connected"; if (dialog) done.restart(); else reset() }

    Connections {
        target: root.net
        function onConnectedChanged() { if (root.net && root.net.connected) root.finish() }
        function onConnectionFailed(reason) {
            if (!root.busy) return
            // the address comes after the password was accepted
            if (root.step >= 3) root.fail(root.noAddress)
            else if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout) root.fail(root.needsPassword ? qsTr("That password is not right. Check it and try again.") : qsTr("The network refused the connection."))
            else if (reason === ConnectionFailReason.WifiNetworkLost) root.fail(qsTr("This network is out of reach right now. Move closer and try again."))
            else root.fail(root.needsPassword ? qsTr("Could not connect. The password may be wrong, or the signal too weak.") : qsTr("Could not connect. The signal may be too weak."))
        }
    }
    Timer { id: guard; interval: 75000; onTriggered: { if (root.net) root.net.disconnect(); root.fail(root.step >= 3 ? root.noAddress : qsTr("The network did not answer in time.")) } }
    Timer { id: done; interval: 1100; onTriggered: root.reset() }
    Timer { id: sweep; interval: 1500; onTriggered: { root.drop(); root.dropping = "" } }
    // NetworkManager's own progress, read only while connecting
    Process {
        running: root.busy && !!Net.wifi
        command: ["nmcli", "device", "monitor", Net.wifi?.name ?? ""]
        environment: ({ LC_ALL: "C" })
        stdout: SplitParser { onRead: l => {
            const s = /checking IP|secondaries/.test(l) ? 4 : /getting IP/.test(l) ? 3 : /need auth|configuring/.test(l) ? 2 : /prepare/.test(l) ? 1 : 0
            if (root.busy && s > root.step) root.step = s
        } }
    }
}
