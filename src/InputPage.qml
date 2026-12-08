import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Keyboard & Touchpad")

    Group {
        title: qsTr("Keyboard")
        note: backend.input.topRow !== "" ? qsTr("Changing the top row opens a terminal that asks for your password.") : ""

        SettingRow {
            icon: "input"
            tile: Ui.tint("yellow")
            title: qsTr("Layouts")
            subtitle: backend.input.layout !== "" ? backend.input.layout.split(",").join(", ").toUpperCase() : ""

            PillButton {
                objectName: "layouts"
                text: qsTr("Change…")
                onClicked: backend.run("input.layouts")
            }
        }
        SettingRow {
            visible: backend.input.topRow === "mediakeys" || backend.input.topRow === "fnkeys"
            title: qsTr("Top row")
            subtitle: qsTr("What the keys above the numbers do without Fn held")

            Segments {
                value: backend.input.topRow
                options: [
                    { value: "mediakeys", label: qsTr("Media keys") },
                    { value: "fnkeys", label: "F1–F12" }
                ]
                onPicked: value => backend.run("input.topRow", [value])
            }
        }
    }

    Group {
        title: qsTr("Touchpad")

        SettingRow {
            visible: backend.input.touchpadDevice !== ""
            title: qsTr("Touchpad")
            subtitle: qsTr("Turn it off when you use a mouse")

            Toggle {
                objectName: "touchpad"
                checked: backend.input.touchpad
                onToggled: value => backend.run("input.touchpad", [value])
            }
        }
        SettingRow {
            visible: backend.input.touchpadDevice === ""
            dimmed: true
            title: backend.input.loaded ? qsTr("This computer has no touchpad") : ""
        }
    }
}
