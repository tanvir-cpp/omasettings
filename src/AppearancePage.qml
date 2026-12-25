import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Appearance")
    section: "appearance"

    readonly property bool changing: backend.busy.indexOf("appearance.theme") >= 0

    CardGrid {
        title: qsTr("Theme")
        model: backend.appearance.themes
        empty: backend.appearance.loaded ? qsTr("No themes found") : qsTr("Loading themes…")
        isCurrent: one => one.name === backend.appearance.theme
        delegate: Card {
            id: look
            required property var modelData
            objectName: "theme-" + modelData.folder
            title: modelData.name
            current: modelData.name === backend.appearance.theme
            locked: page.changing
            backdrop: modelData.background || Ui.track
            picture: modelData.preview || ""
            onClicked: backend.run("appearance.theme", [modelData.name])

            // Its colors, for a theme that ships no preview.
            Row {
                anchors.centerIn: parent
                spacing: Ui.px(6)
                Repeater {
                    model: ["accent", "red", "yellow", "green", "blue", "magenta"]
                    Rectangle {
                        required property string modelData
                        width: Ui.px(14)
                        height: width
                        radius: Ui.round(width / 2)
                        color: look.modelData[modelData] || "transparent"
                    }
                }
            }
        }
    }

    CardGrid {
        title: qsTr("Background")
        model: backend.appearance.backgrounds
        empty: backend.appearance.loaded ? qsTr("This theme has no backgrounds") : ""
        isCurrent: one => one.path === backend.appearance.backgroundPath
        delegate: Card {
            required property var modelData
            required property int index
            objectName: "background-" + index
            title: modelData.name
            current: modelData.path === backend.appearance.backgroundPath
            picture: modelData.picture
            onClicked: backend.run("appearance.background", [modelData.path])
            Icon { anchors.centerIn: parent; visible: modelData.video; name: "video"; size: Ui.px(34) }
        }
    }

    Group {
        title: qsTr("Style")

        SettingRow {
            title: qsTr("Font")
            subtitle: qsTr("Used by terminals, editors and the bar")

            Choice {
                objectName: "fontChoice"
                value: backend.appearance.font
                options: backend.appearance.fonts.map(font => ({ value: font, label: font }))
                onPicked: value => backend.run("appearance.font", [value])
            }
        }
        SettingRow {
            title: qsTr("App icons")

            Choice {
                value: backend.appearance.icons
                options: backend.appearance.iconSets.map(set => ({ value: set, label: set }))
                onPicked: value => backend.run("appearance.icons", [value])
            }
        }
        SettingRow {
            title: qsTr("Background intros")
            subtitle: qsTr("Play a theme's opening animation when its background appears")

            Toggle {
                objectName: "intros"
                checked: backend.appearance.intros
                onToggled: value => backend.run("appearance.intros", [value])
            }
        }
    }

    Group {
        title: qsTr("Windows")

        SettingRow {
            title: qsTr("Corners")
            subtitle: qsTr("Follow the theme, or always sharp or rounded")

            Segments {
                objectName: "corners"
                value: backend.appearance.corners
                options: [
                    { value: "theme", label: qsTr("Theme") },
                    { value: "sharp", label: qsTr("Sharp") },
                    { value: "rounded", label: qsTr("Rounded") }
                ]
                onPicked: value => backend.run("appearance.corners", [value])
            }
        }
        SettingRow {
            title: qsTr("Transparency")
            subtitle: qsTr("How much of the background shows through windows")

            Segments {
                value: backend.appearance.transparency
                options: [
                    { value: "opaque", label: qsTr("Solid") },
                    { value: "transparent", label: qsTr("See-through") },
                    { value: "glassy", label: qsTr("Glass") }
                ]
                onPicked: value => backend.run("appearance.transparency", [value])
            }
        }
        SettingRow {
            title: qsTr("Gaps")
            subtitle: qsTr("Leave space around windows")

            Toggle {
                objectName: "gaps"
                checked: backend.appearance.gaps
                onToggled: value => backend.run("appearance.gaps", [value])
            }
        }
        SettingRow {
            title: qsTr("Animations")
            subtitle: qsTr("With blur and shadows; turn off on a slow graphics card")

            Toggle {
                objectName: "animations"
                checked: backend.appearance.animations
                onToggled: value => backend.run("appearance.animations", [value])
            }
        }
    }
}
