import QtQuick
import qs.services

Section {
    key: "bluetooth"
    group: "Network"
    title: "Bluetooth"
    glyph: "󰂯"
    subtitle: BluetoothControl.message || (BluetoothControl.busy ? "Working..." : "Adapter and nearby devices")
    groups: [{ title: "Adapter", rows: BluetoothControl.adapter ? [
        { type: "toggle", title: "Bluetooth power", read: () => BluetoothControl.powered, write: on => BluetoothControl.run(["power", on ? "on" : "off"]) },
        ...(BluetoothControl.powered ? [{ type: "actions", title: "Discover devices", actions: [{ glyph: "", label: "Scan", run: () => BluetoothControl.run(["scan", "on"]) }] }] : [])
    ] : [{ type: "info", title: "Bluetooth", read: () => "No adapter" }] }, {
        title: "Devices",
        rows: BluetoothControl.devices.filter(device => BluetoothControl.powered && (device.paired || device.name && !/^([0-9a-f]{2}[:-]){5}[0-9a-f]{2}$/i.test(device.name))).map(device => ({
            type: "actions", title: device.name, subtitle: device.connected ? "Connected" : device.paired ? "Paired" : "Nearby",
            actions: [{ glyph: "", label: device.connected ? "Disconnect" : device.paired ? "Connect" : "Pair", run: () => BluetoothControl.run([device.connected ? "disconnect" : device.paired ? "connect" : "pair", device.address]) }]
        }))
    }]
}
