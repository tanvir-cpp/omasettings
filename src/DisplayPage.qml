import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Displays")
    section: "display"

    readonly property var scales: [1, 1.25, 1.5, 1.6, 2, 2.5, 3]

    // A display can end up black or unreadable, so a change to one is taken
    // back unless someone who can see it says to keep it.
    function change(action, monitor, value, previous) {
        if (backend.run(action, [monitor, String(value)]))
            keep.ask(action, [monitor, String(previous)])
    }

    Group {
        SettingRow {
            visible: backend.display.brightness >= 0
            title: qsTr("Brightness")

            Value {
                text: qsTr("%1%").arg(Math.round(brightness.value))
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: Ui.px(40)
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
            title: qsTr("Night light")
            subtitle: qsTr("Warmer colors that are easier on the eyes after dark")

            Toggle {
                objectName: "nightlight"
                checked: backend.display.nightlight
                onToggled: value => backend.run("display.nightlight", [value])
            }
        }
        SettingRow {
            visible: backend.display.textSize > 0
            title: qsTr("Text size")
            subtitle: qsTr("The bar, menus, apps and terminals together")

            PillButton {
                implicitWidth: implicitHeight
                text: "−"
                enabled: backend.display.textSize > 9
                onClicked: backend.run("display.textSize", [backend.display.textSize - 1])
            }
            Label {
                objectName: "textSize"
                text: qsTr("%1 px").arg(backend.display.textSize)
                color: Ui.strong
                font.pixelSize: Ui.px(13)
                horizontalAlignment: Text.AlignHCenter
                Layout.preferredWidth: Ui.px(44)
            }
            PillButton {
                objectName: "textLarger"
                implicitWidth: implicitHeight
                text: "+"
                enabled: backend.display.textSize < 20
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
                    objectName: "mode-" + monitor.modelData.name
                    value: monitor.modelData.mode
                    options: {
                        // The mode in use is listed even when the display's own list rounds it differently.
                        const modes = monitor.modelData.modes.slice()
                        if (modes.indexOf(monitor.modelData.mode) < 0)
                            modes.unshift(monitor.modelData.mode)
                        return modes.map(mode => ({ value: mode, label: mode.replace("x", " × ").replace("@", "  ·  ").replace("Hz", " Hz") }))
                    }
                    onPicked: value => page.change("display.mode", monitor.modelData.name, value, monitor.modelData.mode)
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
                    onPicked: value => page.change("display.scale", monitor.modelData.name, value, monitor.modelData.scale)
                }
            }
            SettingRow {
                visible: !monitor.modelData.disabled
                title: qsTr("Rotation")

                Segments {
                    objectName: "rotation-" + monitor.modelData.name
                    value: monitor.modelData.rotation
                    options: [
                        { value: 0, label: "0°" },
                        { value: 90, label: "90°" },
                        { value: 180, label: "180°" },
                        { value: 270, label: "270°" }
                    ]
                    onPicked: value => page.change("display.rotate", monitor.modelData.name, value, monitor.modelData.rotation)
                }
            }
        }
    }

    Group {
        visible: backend.display.loaded && backend.display.monitors.length === 0
        SettingRow { dimmed: true; title: qsTr("No displays found") }
    }

    Sheet {
        id: keep
        objectName: "keepDisplay"
        property string action
        property var previous: []
        property int left: 0
        function ask(what, values) {
            action = what
            previous = values
            left = 15
            open()
        }
        heading: qsTr("Keep this display setting?")
        text: qsTr("Going back to the previous one in %1 s.").arg(left)
        acceptText: qsTr("Keep")
        rejectText: qsTr("Go back")
        onRejected: backend.run(action, previous)

        Timer {
            interval: 1000
            repeat: true
            running: keep.opened
            onTriggered: if (--keep.left <= 0) keep.reject()
        }
        Connections {
            target: backend
            // It never took effect, so there is nothing to keep or take back.
            function onErrorChanged() { if (backend.error !== "" && keep.opened) keep.close() }
        }
    }
}
