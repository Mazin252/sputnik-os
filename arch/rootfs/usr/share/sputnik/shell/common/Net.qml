pragma Singleton
import Quickshell
import Quickshell.Networking
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

// Network, Bluetooth and power state. Hardware that is not present is reported as absent, never invented.
Singleton {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? devices.find(d => d.type === DeviceType.Wired) ?? null
    readonly property var wifiNet: wifi ? (wifi.networks.values.find(n => n.connected) ?? null) : null
    readonly property bool hasWifi: wifi !== null
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property bool online: !!wifiNet || (wired?.connected ?? false)
    readonly property string icon: wifiNet ? (wifiNet.signalStrength > 0.66 ? "wifi" : wifiNet.signalStrength > 0.33 ? "wifi_2_bar" : "wifi_1_bar") : (wired?.connected ?? false) ? "lan" : hasWifi && !wifiOn ? "wifi_off" : "signal_disconnected"
    readonly property string label: wifiNet ? wifiNet.name : (wired?.connected ?? false) ? qsTr("Wired") : qsTr("Not connected")
    function setWifi(on) { Networking.wifiEnabled = on }
    // Networks that are not saved are only known while the scanner runs, so it has to run for the list AND for the password dialog.
    property bool browsing: false
    readonly property bool scanning: browsing || WifiJoin.dialog || WifiJoin.busy
    function scan(on) { browsing = on }
    Binding { target: root.wifi; when: root.wifi !== null; property: "scannerEnabled"; value: root.scanning; restoreMode: Binding.RestoreNone }
    function level(s) { return s > 0.66 ? 3 : s > 0.33 ? 2 : s > 0 ? 1 : 0 }
    function isOpen(n) { return !!n && (n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe) }
    // ordered by bars, not by exact strength: a row must not jump away under the pointer because the signal moved a little.
    // This array is new after every change. Show it through a ScriptModel, never as a Repeater's model directly.
    readonly property var networks: wifi ? wifi.networks.values.filter(n => n.name).sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (level(b.signalStrength) - level(a.signalStrength)) || a.name.localeCompare(b.name)) : []
    function wifiNamed(name, security) { const l = wifi ? wifi.networks.values.filter(n => n.name === name) : []; return l.find(n => n.security === security) ?? l[0] ?? null }

    // Quickshell looks for the Bluetooth service once, when its Bluetooth type is first used, and never again. The service may start
    // after the desktop (slow start, USB adapter plugged in later), so that type is only loaded (BtApi.qml) once the service runs.
    property var btApi: null
    Process { running: true; command: ["/usr/lib/sputnik/sputnik-bluetooth", "wait"]; onExited: (c, s) => { if (c === 0 && !root.btApi) root.btApi = Qt.createComponent(Quickshell.shellPath("common/BtApi.qml")).createObject(root) } }
    readonly property var bt: btApi?.adapter ?? null
    readonly property bool hasBt: !!bt
    // An adapter switches itself on right after it appears, and Quickshell can miss that moment: it then shows "off" for good.
    // So the real state is read again shortly after, and whenever the quick settings open.
    onBtChanged: if (bt) btCheck.restart()
    function checkBt() { if (hasBt && !btOn && !power.running) power.running = true }
    Timer { id: btCheck; property int left: 3; interval: 1500; repeat: true; onRunningChanged: if (running) left = 3; onTriggered: { root.checkBt(); if (--left <= 0) stop() } }
    Process { id: power; command: ["busctl", "get-property", "org.bluez", root.bt?.dbusPath ?? "/", "org.bluez.Adapter1", "Powered"]; stdout: StdioCollector { onStreamFinished: if (/true/.test(text) && root.hasBt && !root.btOn) root.bt.enabled = true } }
    readonly property bool btOn: bt?.enabled ?? false
    readonly property var btConnected: hasBt ? bt.devices.values.filter(d => d.connected) : []
    // what people can use: devices with a name, and everything that is already paired. Neighbours' nameless beacons stay out
    readonly property var btDevices: hasBt && btOn ? bt.devices.values.filter(d => d.paired || d.connected || (d.deviceName && d.deviceName.replace(/-/g, ":") !== d.address)).sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (a.name || "").localeCompare(b.name || "")) : []
    function btByPath(p) { return hasBt ? bt.devices.values.find(d => d.dbusPath === p) ?? null : null }
    function btIcon(i) { return /head(set|phones)|audio/.test(i) ? "headphones" : /keyboard/.test(i) ? "keyboard" : /mouse/.test(i) ? "mouse" : /phone/.test(i) ? "smartphone" : /gaming/.test(i) ? "sports_esports" : "bluetooth" }
    function setBt(on) {
        if (!hasBt) return
        if (on && btApi.blocked) { Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]); unblocked.restart() } else bt.enabled = on
    }
    Timer { id: unblocked; interval: 700; onTriggered: if (root.hasBt) root.bt.enabled = true }
    // searching costs power and disturbs sound over Bluetooth: only while the device list is open, and not during pairing
    property bool btBrowsing: false
    readonly property bool btSearch: (btBrowsing || BtJoin.dialog) && btOn && !BtJoin.busy      // dialog: BlueZ forgets a found device after 30 s, "Try again" needs it
    Binding { target: root.bt; when: root.hasBt && root.btOn; property: "discovering"; value: root.btSearch; restoreMode: Binding.RestoreNone }

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: !!battery && battery.ready && battery.isLaptopBattery
    readonly property real charge: hasBattery ? battery.percentage : 0
    readonly property bool charging: hasBattery && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged || battery.state === UPowerDeviceState.PendingCharge)
    readonly property string batteryIcon: charging ? "battery_charging_full" : charge > 0.9 ? "battery_full" : charge > 0.7 ? "battery_5_bar" : charge > 0.45 ? "battery_4_bar" : charge > 0.2 ? "battery_2_bar" : "battery_alert"
    readonly property int powerProfile: PowerProfiles.profile
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile
    function setPower(p) { PowerProfiles.profile = p }
    readonly property string powerName: powerProfile === PowerProfile.PowerSaver ? qsTr("Power saver") : powerProfile === PowerProfile.Performance ? qsTr("Performance") : qsTr("Balanced")
}
