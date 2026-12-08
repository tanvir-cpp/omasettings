import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Appearance")

    readonly property bool changing: backend.busy.indexOf("appearance.theme") >= 0

    Group {
        title: qsTr("Style")

        SettingRow {
            icon: "appearance"
            tile: Ui.tint("magenta")
            title: qsTr("Theme")
            subtitle: qsTr("Pick another one below")
            Label { objectName: "themeName"; text: backend.appearance.theme; color: Ui.muted }
        }
        SettingRow {
            title: qsTr("Background")
            subtitle: backend.appearance.background

            PillButton {
                objectName: "nextBackground"
                text: qsTr("Next")
                busy: backend.busy.indexOf("appearance.nextBackground") >= 0
                onClicked: backend.run("appearance.nextBackground")
            }
        }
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
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8

        Label {
            Layout.leftMargin: 4
            text: qsTr("Themes")
            color: Ui.muted
            font.pixelSize: 12
            font.weight: Font.DemiBold
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 0.6
        }

        GridLayout {
            id: grid
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor(width / 210))
            columnSpacing: 14
            rowSpacing: 14

            Repeater {
                model: backend.appearance.themes
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool current: modelData.name === backend.appearance.theme
                    objectName: "theme-" + modelData.folder
                    Layout.fillWidth: true
                    Layout.preferredHeight: width * 0.56 + 40
                    radius: Ui.radius
                    color: Ui.panel
                    border.width: current ? 2 : 1
                    border.color: current ? theme.accent : area.containsMouse ? Ui.faint : Ui.line

                    // The theme's own preview, or its colors when it ships none.
                    Rectangle {
                        id: preview
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 6
                        height: parent.height - 46
                        radius: Ui.round(Math.max(0, Ui.radius - 4))
                        color: card.modelData.background || Ui.track
                        clip: true

                        Image {
                            anchors.fill: parent
                            visible: status === Image.Ready
                            source: card.modelData.preview || ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 480
                        }
                        Row {
                            anchors.centerIn: parent
                            spacing: 6
                            visible: !card.modelData.preview
                            Repeater {
                                model: ["accent", "red", "yellow", "green", "blue", "magenta"]
                                Rectangle {
                                    required property string modelData
                                    width: 14
                                    height: 14
                                    radius: Ui.round(7)
                                    color: card.modelData[modelData] || "transparent"
                                }
                            }
                        }
                    }
                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        height: 40
                        spacing: 8

                        Label {
                            Layout.fillWidth: true
                            text: card.modelData.name
                            color: Ui.strong
                            font.pixelSize: 13
                            font.weight: card.current ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                        }
                        Icon { name: "check"; size: 15; color: theme.accent; visible: card.current }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !card.current && !page.changing
                        onClicked: backend.run("appearance.theme", [card.modelData.name])
                    }
                }
            }
        }
        Label {
            Layout.leftMargin: 4
            visible: backend.appearance.themes.length === 0
            text: backend.appearance.loaded ? qsTr("No themes found") : qsTr("Loading themes…")
            color: Ui.muted
        }
    }
}
