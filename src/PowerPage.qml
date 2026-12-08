import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Power & Battery")

    readonly property var names: ({
        "power-saver": qsTr("Power saver"),
        "balanced": qsTr("Balanced"),
        "performance": qsTr("Performance")
    })
    readonly property bool limitable: backend.power.chargeLimit === "on" || backend.power.chargeLimit === "off"

    Group {
        title: qsTr("Power mode")
        visible: backend.power.profiles.available.length > 0

        SettingRow {
            icon: "power"
            tile: Ui.tint("green")
            title: qsTr("Mode")
            subtitle: qsTr("Remembered separately for battery and for mains power")

            Segments {
                objectName: "profile"
                value: backend.power.profiles.active
                options: backend.power.profiles.available.map(name => ({ value: name, label: page.names[name] || name }))
                onPicked: value => backend.run("power.profile", [value])
            }
        }
    }

    Group {
        title: qsTr("Battery")
        visible: backend.power.hasBattery

        SettingRow {
            title: qsTr("Status")
            subtitle: backend.power.battery
        }
        SettingRow {
            visible: page.limitable
            title: qsTr("Limit charging")
            subtitle: qsTr("Stops short of full to keep the battery healthy for longer")

            Toggle {
                objectName: "chargeLimit"
                checked: backend.power.chargeLimit === "on"
                onToggled: value => backend.run("power.chargeLimit", [value])
            }
        }
    }

    Group {
        title: qsTr("When idle")

        SettingRow {
            title: qsTr("Stay awake")
            subtitle: qsTr("Keeps the screen on and the computer from locking")

            Toggle {
                objectName: "stayAwake"
                checked: backend.power.stayAwake
                onToggled: value => backend.run("power.stayAwake", [value])
            }
        }
        SettingRow {
            title: qsTr("Screensaver")
            subtitle: qsTr("Shown before the screen turns off")

            Toggle {
                checked: backend.power.screensaver
                onToggled: value => backend.run("power.screensaver", [value])
            }
        }
    }
}
