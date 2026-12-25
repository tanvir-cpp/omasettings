import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Language & Region")
    section: "region"

    Group {
        SettingRow {
            title: qsTr("Language")
            subtitle: qsTr("Used by the desktop and the apps that follow it")

            Choice {
                objectName: "languageChoice"
                value: backend.region.language
                options: backend.region.languages.map(language => ({ value: language.code, label: language.name,
                                                                    detail: language.english }))
                onPicked: value => backend.run("region.language", [value])
            }
        }
        SettingRow {
            title: qsTr("Formats")
            subtitle: qsTr("How dates, times and numbers are written")

            Choice {
                value: backend.region.formats
                options: [{ value: "default", label: qsTr("Same as the language"), detail: "" }].concat(
                    backend.region.formatList.map(format => ({ value: format.code, label: format.name,
                                                              detail: format.sample })))
                onPicked: value => backend.run("region.formats", [value])
            }
        }
        SettingRow {
            title: qsTr("Chinese, Japanese and Korean text")
            subtitle: qsTr("Which region's letterforms to draw; changing it restarts the bar")

            Choice {
                objectName: "cjkChoice"
                value: backend.region.cjk
                options: [
                    { value: "default", label: qsTr("Automatic") },
                    { value: "jp", label: qsTr("Japanese") },
                    { value: "kr", label: qsTr("Korean") },
                    { value: "sc", label: qsTr("Simplified Chinese") },
                    { value: "tc", label: qsTr("Traditional Chinese (Taiwan)") },
                    { value: "hk", label: qsTr("Traditional Chinese (Hong Kong)") }
                ]
                onPicked: value => backend.run("region.cjk", [value])
            }
        }
    }

    Group {
        title: qsTr("Time")

        SettingRow {
            title: qsTr("Time zone")

            Choice {
                objectName: "timezoneChoice"
                value: backend.region.timezone
                options: backend.region.timezones.map(zone => ({ value: zone, label: zone.replace(/_/g, " ") }))
                onPicked: value => backend.run("region.timezone", [value])
            }
        }
    }
}
