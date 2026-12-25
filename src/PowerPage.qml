import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Power & Battery")
    section: "power"

    readonly property var names: ({
        "power-saver": qsTr("Power saver"),
        "balanced": qsTr("Balanced"),
        "performance": qsTr("Performance")
    })
    // "once" and "mixed" (two batteries that differ) are still a limit that can be set.
    readonly property bool limitable: ["on", "off", "once", "mixed"].indexOf(backend.power.chargeLimit) >= 0

    Group {
        title: qsTr("Power mode")
        visible: backend.power.profiles.available.length > 0

        SettingRow {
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
            title: qsTr("Charging")
            subtitle: qsTr("Stopping short of full keeps the battery healthy for longer")

            Segments {
                objectName: "chargeLimit"
                value: backend.power.chargeLimit
                options: [
                    { value: "on", label: qsTr("Limited") },
                    { value: "once", label: qsTr("Full once") },
                    { value: "off", label: qsTr("Full") }
                ]
                onPicked: value => backend.run("power.chargeLimit", [value])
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
                objectName: "screensaver"
                checked: backend.power.screensaver
                onToggled: value => backend.run("power.screensaver", [value])
            }
        }
    }
}
