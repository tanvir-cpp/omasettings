import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Desktop & Dock")
    section: "desktop"

    readonly property var positions: [
        { value: "top", label: qsTr("Top") },
        { value: "bottom", label: qsTr("Bottom") },
        { value: "left", label: qsTr("Left") },
        { value: "right", label: qsTr("Right") }
    ]

    Group {
        title: qsTr("Bar")

        SettingRow {
            title: qsTr("Position")
            Segments {
                objectName: "barPosition"
                value: backend.desktop.barPosition
                options: page.positions
                onPicked: value => backend.run("desktop.barPosition", [value])
            }
        }
        SettingRow {
            title: qsTr("Background")
            Segments {
                value: backend.desktop.barBackground
                options: [
                    { value: "opaque", label: qsTr("Solid") },
                    { value: "glassy", label: qsTr("Glass") },
                    { value: "none", label: qsTr("None") }
                ]
                onPicked: value => backend.run("desktop.barBackground", [value])
            }
        }
    }

    Group {
        title: qsTr("Dock")

        SettingRow {
            title: qsTr("Show the dock")
            subtitle: qsTr("On workspaces with floating windows")
            Choice {
                value: backend.desktop.dockVisibility
                options: [
                    { value: "always", label: qsTr("Always") },
                    { value: "first-app", label: qsTr("Until a window opens") },
                    { value: "hidden", label: qsTr("At the screen edge") },
                    { value: "off", label: qsTr("Never") }
                ]
                onPicked: value => backend.run("desktop.dockVisibility", [value])
            }
        }
        SettingRow {
            title: qsTr("Position")
            Segments {
                value: backend.desktop.dockPosition
                options: page.positions
                onPicked: value => backend.run("desktop.dockPosition", [value])
            }
        }
        SettingRow {
            title: qsTr("Background")
            Segments {
                value: backend.desktop.dockBackground
                options: [
                    { value: "auto", label: qsTr("Automatic") },
                    { value: "glassy", label: qsTr("Glass") },
                    { value: "none", label: qsTr("None") }
                ]
                onPicked: value => backend.run("desktop.dockBackground", [value])
            }
        }
    }

    Group {
        title: qsTr("Windows")

        SettingRow {
            title: qsTr("New workspaces")
            subtitle: qsTr("How windows are arranged unless a workspace says otherwise")
            Segments {
                value: backend.desktop.layout
                options: [
                    { value: "dwindle", label: qsTr("Tiled") },
                    { value: "floating", label: qsTr("Floating") },
                    { value: "scrolling", label: qsTr("Scrolling") }
                ]
                onPicked: value => backend.run("desktop.layout", [value])
            }
        }
        SettingRow {
            title: qsTr("Square lone windows")
            subtitle: qsTr("Center a window that has a workspace to itself, instead of filling a wide screen")

            Toggle {
                objectName: "square"
                checked: backend.desktop.square
                onToggled: value => backend.run("desktop.square", [value])
            }
        }
    }

    Group {
        title: qsTr("Notifications")

        SettingRow {
            title: qsTr("Do not disturb")
            subtitle: qsTr("Notifications wait quietly instead of popping up")

            Toggle {
                objectName: "silenced"
                checked: backend.desktop.silenced
                onToggled: value => backend.run("desktop.silenced", [value])
            }
        }
    }
}
