import Quickshell.Bluetooth
import QtQuick
// The Bluetooth adapter. Created by Net.qml when the Bluetooth service is running, not earlier.
QtObject {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool blocked: adapter !== null && adapter.state === BluetoothAdapterState.Blocked
}
