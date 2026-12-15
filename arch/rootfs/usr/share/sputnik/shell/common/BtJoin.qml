pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Pairing and connecting a Bluetooth device. /usr/lib/sputnik/sputnik-bluetooth (native/bluetooth.c) does the work: it answers
// BlueZ's questions about codes, marks the device as trusted (or headphones never come back by themselves) and connects it.
Singleton {
    id: root
    property string path: ""
    property string name: ""
    property string icon: ""
    property string phase: ""               // "" | pairing | connecting | confirm | allow | show | pin | passkey | connected | paired | failed
    property string code: ""
    property string error: ""
    property string screenName: ""
    property bool dialog: false             // pairing always shows it, reconnecting only when it failed
    readonly property bool busy: work.running
    readonly property bool asks: phase === "pin" || phase === "passkey"

    function start(d, screen) {
        if (!d || d.connected) return
        if (busy) { if (d.dbusPath === path) { dialog = true; return } return }       // one at a time
        path = d.dbusPath; name = d.name || d.deviceName || d.address; icon = d.icon ?? ""; code = ""; error = ""; screenName = screen || ""
        dialog = !d.paired; go(d.paired ? "connect" : "pair")
    }
    function go(how) { phase = how === "pair" ? "pairing" : "connecting"; error = ""; code = ""; work.how = how; work.running = true }
    function retry() { if (!busy && path) { const d = Net.btByPath(path); if (d) go(d.paired ? "connect" : "pair"); else { phase = "failed"; error = qsTr("The device is not in reach. Switch on its pairing mode.") } } }
    function answer(yes) { if (busy) { work.write(yes ? "yes\n" : "no\n"); phase = "pairing" } }
    function send(text) { if (busy && text) { work.write("text " + text + "\n"); phase = "pairing" } }
    function cancel() { const s = screenName; if (busy) work.write("cancel\n"); reset(); Panels.page = "bt"; Panels.showOn("quicksettings", s) }
    function reset() { done.stop(); dialog = false; phase = ""; code = ""; error = "" }
    function explain(r) {
        if (/AuthenticationCanceled|AuthenticationRejected/.test(r)) return qsTr("The other device refused.")
        if (/AuthenticationFailed/.test(r)) return qsTr("The code did not match. Try again.")
        if (/AuthenticationTimeout|NoReply/.test(r)) return qsTr("The other device did not answer in time.")
        if (/key-missing|refused/i.test(r)) return qsTr("The device has forgotten this computer. Remove it from the list and pair it again.")
        if (/UnknownObject|UnknownMethod|DoesNotExist/.test(r)) return qsTr("The device is not in reach. Switch on its pairing mode.")
        if (/page-timeout|ConnectionAttemptFailed|host-down|abort/.test(r)) return qsTr("The device did not answer. Check that it is on and close by.")
        if (/NotReady|ServiceUnknown/.test(r)) return qsTr("Bluetooth is off")
        return qsTr("Could not connect. Switch the device off and on, then try again.")
    }
    function said(l) {
        if (!path || (!dialog && !phase)) return           // an attempt that was cancelled
        const i = l.indexOf(" "), k = i < 0 ? l : l.slice(0, i), rest = i < 0 ? "" : l.slice(i + 1)
        if (k === "error") { if (/^Canceled/.test(rest)) return; phase = "failed"; error = explain(rest); if (!dialog && Panels.open === "quicksettings") Panels.close(); dialog = true }
        else if (k === "connected" || k === "paired") { phase = k; if (dialog) done.restart(); else reset() }
        else { code = rest; phase = k }
    }
    Process {
        id: work
        property string how: "pair"
        command: ["/usr/lib/sputnik/sputnik-bluetooth", how, root.path]
        stdinEnabled: true
        stdout: SplitParser { onRead: l => root.said(l) }
        onExited: (c, s) => { if (root.phase && !["failed", "connected", "paired", ""].includes(root.phase)) root.said("error Failed") }
    }
    Timer { id: done; interval: 1300; onTriggered: root.reset() }
}
