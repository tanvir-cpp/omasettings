import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Bluetooth")
    section: "bluetooth"

    readonly property var status: backend.bluetooth.status
    readonly property bool available: status.available === true
    readonly property bool on: status.powered === true
    readonly property var mine: backend.bluetooth.devices.filter(device => device.paired)
    readonly property var nearby: backend.bluetooth.devices.filter(device => !device.paired)

    function busy(key) { return backend.busy.indexOf(key) >= 0 }

    Group {
        SettingRow {
            title: qsTr("Bluetooth")
            subtitle: !backend.bluetooth.loaded ? ""
                      : !page.available ? qsTr("This computer has no Bluetooth adapter")
                      : page.on ? qsTr("Discoverable as %1").arg(page.status.controller ? page.status.controller.alias : "")
                      : qsTr("Off")

            Toggle {
                objectName: "bluetoothToggle"
                enabled: page.available
                checked: page.on
                onToggled: value => backend.run("bluetooth.power", [value])
            }
        }
    }

    Group {
        title: qsTr("My devices")
        visible: page.on

        Repeater {
            model: page.mine
            delegate: SettingRow {
                id: device
                required property var modelData
                readonly property string name: modelData.label || modelData.name || modelData.address
                readonly property bool working: page.busy("bluetooth.connect:" + modelData.address)
                                                || page.busy("bluetooth.disconnect:" + modelData.address)
                title: name
                subtitle: !modelData.connected ? qsTr("Not connected")
                          : modelData.battery !== null && modelData.battery !== undefined
                            ? qsTr("Connected · %1% battery").arg(modelData.battery)
                            : qsTr("Connected")

                PillButton {
                    objectName: "forgetDevice"
                    text: qsTr("Forget…")
                    danger: true
                    busy: page.busy("bluetooth.forget:" + device.modelData.address)
                    onClicked: {
                        forget.heading = qsTr("Forget %1?").arg(device.name)
                        forget.ask("bluetooth.forget", [device.modelData.address])
                    }
                }
                PillButton {
                    text: device.working ? qsTr("Working…")
                          : device.modelData.connected ? qsTr("Disconnect") : qsTr("Connect")
                    busy: device.working
                    onClicked: backend.run(device.modelData.connected ? "bluetooth.disconnect" : "bluetooth.connect",
                                           [device.modelData.address])
                }
            }
        }
        SettingRow {
            visible: page.mine.length === 0
            dimmed: true
            title: qsTr("No paired devices")
        }
    }

    Group {
        title: qsTr("Nearby devices")
        visible: page.on
        action: PillButton {
            objectName: "scanBluetooth"
            text: page.busy("bluetooth.scan") ? qsTr("Scanning…") : qsTr("Scan")
            busy: page.busy("bluetooth.scan")
            onClicked: backend.run("bluetooth.scan")
        }

        Repeater {
            model: page.nearby
            delegate: SettingRow {
                id: found
                required property var modelData
                readonly property bool pairing: page.busy("bluetooth.pair:" + modelData.address)
                title: modelData.label || modelData.name || modelData.address
                subtitle: modelData.address

                PillButton {
                    text: found.pairing ? qsTr("Pairing…") : qsTr("Pair")
                    busy: found.pairing
                    onClicked: backend.run("bluetooth.pair", [found.modelData.address])
                }
            }
        }
        SettingRow {
            visible: page.nearby.length === 0
            dimmed: true
            title: qsTr("Put a device in pairing mode, then scan")
        }
    }

    Confirm {
        id: forget
        text: qsTr("Using it again will need it paired again.")
        acceptText: qsTr("Forget")
        danger: true
    }
}
