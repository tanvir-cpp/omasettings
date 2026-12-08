import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Displays")

    readonly property var scales: [1, 1.25, 1.5, 1.6, 2, 2.5, 3]

    Group {
        SettingRow {
            icon: "sun"
            tile: Ui.tint("yellow")
            visible: backend.display.brightness >= 0
            title: qsTr("Brightness")

            Label {
                text: qsTr("%1%").arg(Math.round(brightness.value))
                color: Ui.muted
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: 44
            }
            Slide {
                id: brightness
                objectName: "brightness"
                from: 1
                source: Math.max(1, backend.display.brightness)
                onChanged: value => backend.run("display.brightness", [Math.round(value)])
            }
        }
        SettingRow {
            icon: "moon"
            tile: Ui.tint("orange")
            title: qsTr("Night light")
            subtitle: qsTr("Warmer colors that are easier on the eyes after dark")

            Toggle {
                objectName: "nightlight"
                checked: backend.display.nightlight
                onToggled: value => backend.run("display.nightlight", [value])
            }
        }
        SettingRow {
            icon: "appearance"
            tile: Ui.tint("cyan")
            visible: backend.display.textSize > 0
            title: qsTr("Text size")
            subtitle: qsTr("The bar, menus, apps and terminals together")

            PillButton {
                implicitWidth: 34
                text: "−"
                enabled: backend.display.textSize > 8
                onClicked: backend.run("display.textSize", [backend.display.textSize - 1])
            }
            Label {
                objectName: "textSize"
                text: qsTr("%1 px").arg(backend.display.textSize)
                color: Ui.strong
                horizontalAlignment: Text.AlignHCenter
                Layout.preferredWidth: 48
            }
            PillButton {
                objectName: "textLarger"
                implicitWidth: 34
                text: "+"
                enabled: backend.display.textSize < 32
                onClicked: backend.run("display.textSize", [backend.display.textSize + 1])
            }
        }
    }

    Repeater {
        model: backend.display.monitors
        delegate: Group {
            id: monitor
            required property var modelData
            title: modelData.label ? qsTr("%1 · %2").arg(modelData.name).arg(modelData.label) : modelData.name

            SettingRow {
                visible: monitor.modelData.disabled
                dimmed: true
                title: qsTr("This display is turned off")
            }
            SettingRow {
                visible: !monitor.modelData.disabled
                title: qsTr("Resolution")
                subtitle: qsTr("Size and refresh rate")

                Choice {
                    value: monitor.modelData.mode
                    options: {
                        // The mode in use is listed even when the display's own list rounds it differently.
                        const modes = monitor.modelData.modes.slice()
                        if (modes.indexOf(monitor.modelData.mode) < 0)
                            modes.unshift(monitor.modelData.mode)
                        return modes.map(mode => ({ value: mode, label: mode.replace("x", " × ").replace("@", "  ·  ").replace("Hz", " Hz") }))
                    }
                    onPicked: value => backend.run("display.mode", [monitor.modelData.name, value])
                }
            }
            SettingRow {
                visible: !monitor.modelData.disabled
                title: qsTr("Scale")
                subtitle: qsTr("Larger makes everything on this display bigger")

                Choice {
                    value: monitor.modelData.scale
                    options: {
                        const all = page.scales.slice()
                        if (all.indexOf(monitor.modelData.scale) < 0)
                            all.push(monitor.modelData.scale)
                        all.sort((a, b) => a - b)
                        return all.map(scale => ({ value: scale, label: qsTr("%1%").arg(Math.round(scale * 100)) }))
                    }
                    onPicked: value => backend.run("display.scale", [monitor.modelData.name, String(value)])
                }
            }
            SettingRow {
                visible: !monitor.modelData.disabled
                title: qsTr("Rotation")

                Segments {
                    value: monitor.modelData.rotation
                    options: [
                        { value: 0, label: "0°" },
                        { value: 90, label: "90°" },
                        { value: 180, label: "180°" },
                        { value: 270, label: "270°" }
                    ]
                    onPicked: value => backend.run("display.rotate", [monitor.modelData.name, String(value)])
                }
            }
        }
    }

    Group {
        visible: backend.display.loaded && backend.display.monitors.length === 0
        SettingRow { dimmed: true; title: qsTr("No displays found") }
    }
}
