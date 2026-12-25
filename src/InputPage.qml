import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Keyboard & Touchpad")
    section: "input"

    Group {
        title: qsTr("Keyboard")
        note: backend.input.topRow !== "" ? qsTr("Changing the top row opens a terminal that asks for your password.") : ""

        SettingRow {
            title: qsTr("Layouts")
            subtitle: backend.input.layout !== "" ? backend.input.layout.split(",").join(", ").toUpperCase() : ""

            PillButton {
                objectName: "layouts"
                text: qsTr("Change…")
                onClicked: backend.run("input.layouts")
            }
        }
        SettingRow {
            title: qsTr("Input methods")
            subtitle: qsTr("For typing Chinese, Japanese or Korean")

            PillButton {
                objectName: "methods"
                text: qsTr("Change…")
                onClicked: backend.run("input.methods")
            }
        }
        SettingRow {
            // A backlight has a handful of steps, a different number on each keyboard.
            visible: backend.input.backlight >= 0
            title: qsTr("Backlight")

            PillButton {
                implicitWidth: implicitHeight
                text: "−"
                enabled: backend.input.backlight > 0
                onClicked: backend.run("input.backlight", ["down"])
            }
            Label {
                objectName: "backlight"
                text: qsTr("%1%").arg(backend.input.backlight)
                color: Ui.strong
                font.pixelSize: Ui.px(13)
                horizontalAlignment: Text.AlignHCenter
                Layout.preferredWidth: Ui.px(44)
            }
            PillButton {
                objectName: "backlightUp"
                implicitWidth: implicitHeight
                text: "+"
                enabled: backend.input.backlight < 100
                onClicked: backend.run("input.backlight", ["up"])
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
        title: qsTr("Touch")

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
        SettingRow {
            visible: backend.input.touchscreenDevice !== ""
            title: qsTr("Touchscreen")
            subtitle: qsTr("React to fingers on the screen")

            Toggle {
                objectName: "touchscreen"
                checked: backend.input.touchscreen
                onToggled: value => backend.run("input.touchscreen", [value])
            }
        }
    }
}
