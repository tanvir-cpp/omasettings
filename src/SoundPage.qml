import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Sound")
    section: "sound"

    function device(list, name) {
        for (let i = 0; i < list.length; ++i) {
            if (list[i].name === name)
                return list[i]
        }
        return null
    }
    readonly property var output: device(backend.sound.outputs, backend.sound.output)
    readonly property var input: device(backend.sound.inputs, backend.sound.input)

    Group {
        title: qsTr("Output")

        SettingRow {
            visible: page.output !== null
            icon: page.output && page.output.muted ? "muted" : "sound"
            title: qsTr("Volume")

            Value {
                text: qsTr("%1%").arg(Math.round(volume.value))
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: Ui.px(40)
            }
            Slide {
                id: volume
                objectName: "volume"
                source: page.output ? page.output.volume : 0
                onChanged: value => backend.run("sound.volume", [page.output.name, Math.round(value)])
            }
            PillButton {
                objectName: "mute"
                text: page.output && page.output.muted ? qsTr("Unmute") : qsTr("Mute")
                onClicked: backend.run("sound.mute", [page.output.name, !page.output.muted])
            }
        }
        Repeater {
            model: backend.sound.outputs
            delegate: SettingRow {
                id: sink
                required property var modelData
                readonly property bool current: modelData.name === backend.sound.output
                clickable: !current
                title: modelData.label
                subtitle: modelData.port
                onClicked: backend.run("sound.output", [modelData.id, modelData.name])

                Icon { objectName: sink.current ? "currentOutput" : ""; name: "check"; color: theme.accent; visible: sink.current }
            }
        }
        SettingRow {
            visible: backend.sound.outputs.length === 0
            dimmed: true
            title: backend.sound.loaded ? qsTr("No output devices found") : qsTr("Looking for devices…")
        }
        SettingRow {
            visible: backend.sound.tunable
            title: qsTr("Speaker tuning")
            subtitle: qsTr("Fuller sound from this laptop's own speakers")

            Toggle {
                objectName: "tuning"
                checked: backend.sound.tuned
                onToggled: value => backend.run("sound.tuning", [value])
            }
        }
    }

    Group {
        title: qsTr("Input")

        SettingRow {
            visible: page.input !== null
            icon: "mic"
            title: qsTr("Input level")

            Value {
                text: qsTr("%1%").arg(Math.round(level.value))
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: Ui.px(40)
            }
            Slide {
                id: level
                objectName: "inputLevel"
                source: page.input ? page.input.volume : 0
                onChanged: value => backend.run("sound.inputVolume", [page.input.name, Math.round(value)])
            }
            PillButton {
                text: page.input && page.input.muted ? qsTr("Unmute") : qsTr("Mute")
                onClicked: backend.run("sound.inputMute", [page.input.name, !page.input.muted])
            }
        }
        Repeater {
            model: backend.sound.inputs
            delegate: SettingRow {
                id: mic
                required property var modelData
                readonly property bool current: modelData.name === backend.sound.input
                clickable: !current
                title: modelData.label
                subtitle: modelData.port
                onClicked: backend.run("sound.input", [modelData.id, modelData.name])

                Icon { name: "check"; color: theme.accent; visible: mic.current }
            }
        }
        SettingRow {
            visible: backend.sound.inputs.length === 0
            dimmed: true
            title: backend.sound.loaded ? qsTr("No microphones found") : qsTr("Looking for devices…")
        }
    }
}
