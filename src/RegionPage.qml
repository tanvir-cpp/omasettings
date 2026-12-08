import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Language & Region")

    Group {
        SettingRow {
            icon: "region"
            tile: Ui.tint("green")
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
    }

    Group {
        title: qsTr("Time")
        note: qsTr("Changing the time zone opens a terminal that asks for your password.")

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
