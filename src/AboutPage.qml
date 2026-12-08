import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("About")

    readonly property var machine: backend.about.machine
    function size(bytes, unit) {
        // Memory is counted in powers of 1024, disks in powers of 1000, as on the box.
        const value = bytes / Math.pow(unit, 3)
        return qsTr("%1 GB").arg(value.toLocaleString(Qt.locale(translator.language), "f", value < 100 ? 1 : 0))
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 132
        radius: Ui.radius
        color: Ui.panel
        border.color: Ui.line

        RowLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 20

            Rectangle {
                Layout.preferredWidth: 76
                Layout.preferredHeight: 76
                radius: Ui.round(18)
                color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.16)
                Icon { anchors.centerIn: parent; name: "display"; size: 38; weight: 1.5; color: theme.accent }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Label {
                    objectName: "hostname"
                    Layout.fillWidth: true
                    text: page.machine.hostname || ""
                    color: Ui.strong
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Label {
                    Layout.fillWidth: true
                    text: backend.about.version !== "" ? qsTr("Omarchy %1").arg(backend.about.version)
                                                       : (page.machine.system || "")
                    color: Ui.muted
                    elide: Text.ElideRight
                }
            }
            PillButton {
                objectName: "rename"
                text: qsTr("Rename…")
                onClicked: backend.run("about.hostname")
            }
        }
    }

    Group {
        title: qsTr("Software")

        SettingRow {
            title: qsTr("Updates")
            subtitle: !backend.about.updateChecked ? qsTr("Checking for updates…")
                      : backend.about.updateAvailable ? qsTr("An update is ready to install")
                      : qsTr("Everything is up to date")

            PillButton {
                objectName: "update"
                text: qsTr("Update…")
                primary: backend.about.updateAvailable
                onClicked: backend.run("about.update")
            }
        }
        SettingRow {
            title: qsTr("Release channel")
            Label { text: backend.about.channel || "—"; color: Ui.muted }
        }
        SettingRow {
            title: qsTr("Last updated")
            Label { text: backend.about.updated || "—"; color: Ui.muted }
        }
        SettingRow {
            title: qsTr("Kernel")
            Label { text: page.machine.kernel || "—"; color: Ui.muted }
        }
    }

    Group {
        title: qsTr("Hardware")

        SettingRow {
            title: qsTr("Processor")
            Label {
                text: page.machine.processor || "—"
                color: Ui.muted
                elide: Text.ElideRight
                Layout.maximumWidth: 380
            }
        }
        SettingRow {
            title: qsTr("Memory")
            Label { text: page.machine.memory ? page.size(page.machine.memory, 1024) : "—"; color: Ui.muted }
        }
        SettingRow {
            title: qsTr("Storage")
            subtitle: page.machine.diskTotal
                      ? qsTr("%1 used of %2").arg(page.size(page.machine.diskUsed, 1000)).arg(page.size(page.machine.diskTotal, 1000))
                      : ""

            Rectangle {
                Layout.preferredWidth: 180
                Layout.preferredHeight: 6
                radius: Ui.round(3)
                color: Ui.track
                Rectangle {
                    width: parent.width * (page.machine.diskTotal ? page.machine.diskUsed / page.machine.diskTotal : 0)
                    height: parent.height
                    radius: parent.radius
                    color: theme.accent
                }
            }
        }
    }
}
