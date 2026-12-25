import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("About")
    section: "about"

    readonly property var machine: backend.about.machine
    readonly property var update: backend.updates.update
    readonly property bool checking: backend.updates.reading || !backend.updates.loaded
    function size(bytes, unit) {
        // Memory is counted in powers of 1024, disks in powers of 1000, as on the box.
        const value = bytes / Math.pow(unit, 3)
        return qsTr("%1 GB").arg(value.toLocaleString(Qt.locale(translator.language), "f", value < 100 ? 1 : 0))
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Ui.px(116)
        radius: Ui.radius
        color: Ui.panel
        border.color: Ui.line

        RowLayout {
            anchors.fill: parent
            anchors.margins: Ui.px(22)
            spacing: Ui.px(18)

            Rectangle {
                Layout.preferredWidth: Ui.px(68)
                Layout.preferredHeight: Ui.px(68)
                radius: Ui.round(Ui.px(16))
                color: Ui.tinted
                Icon { anchors.centerIn: parent; name: "display"; size: Ui.px(34); weight: 1.5; color: theme.accent }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Label {
                    objectName: "hostname"
                    Layout.fillWidth: true
                    text: page.machine.hostname || ""
                    color: Ui.strong
                    font.pixelSize: Ui.px(22)
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Label {
                    Layout.fillWidth: true
                    text: backend.about.version !== "" ? qsTr("Omarchy %1").arg(backend.about.version)
                                                       : (page.machine.system || "")
                    color: Ui.muted
                    font.pixelSize: Ui.px(13)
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
            subtitle: page.checking ? qsTr("Checking for updates…")
                      : page.update.state === "available"
                        ? (page.update.detail ? qsTr("Ready to install: %1").arg(page.update.detail)
                                              : qsTr("An update is ready to install"))
                      : page.update.state === "current" ? qsTr("Omarchy is up to date")
                      : qsTr("Couldn't check for updates. Are you online?")

            PillButton {
                objectName: "checkUpdates"
                visible: page.checking || page.update.state !== "available"
                text: page.update.state === "unknown" && !page.checking ? qsTr("Try again") : qsTr("Check")
                busy: page.checking
                onClicked: backend.refresh("updates")
            }
            PillButton {
                objectName: "update"
                text: qsTr("Update…")
                primary: !page.checking && page.update.state === "available"
                onClicked: backend.run("about.update")
            }
        }
        SettingRow {
            title: qsTr("Release channel")
            subtitle: qsTr("Stable suits most people; the others get changes sooner, and break more")

            Choice {
                objectName: "channelChoice"
                value: backend.about.channel
                options: [
                    { value: "stable", label: qsTr("Stable") },
                    { value: "rc", label: qsTr("Release candidate") },
                    { value: "edge", label: qsTr("Edge") }
                ]
                onPicked: value => {
                    asked = undefined
                    channel.heading = qsTr("Switch to %1?").arg(labelFor(value))
                    channel.ask("about.channel", [value])
                }
            }
        }
        SettingRow {
            title: qsTr("Firmware")
            subtitle: qsTr("Updates from the makers of this computer's parts")
            PillButton { objectName: "firmware"; text: qsTr("Update…"); onClicked: backend.run("about.firmware") }
        }
        SettingRow {
            title: qsTr("Last updated")
            Value { text: backend.about.updated || "—" }
        }
        SettingRow {
            title: qsTr("Kernel")
            Value { text: page.machine.kernel || "—" }
        }
    }

    Group {
        title: qsTr("Hardware")

        SettingRow {
            title: qsTr("Processor")
            Value {
                text: page.machine.processor || "—"
                Layout.maximumWidth: Ui.px(380)
            }
        }
        SettingRow {
            title: qsTr("Memory")
            Value { text: page.machine.memory ? page.size(page.machine.memory, 1024) : "—" }
        }
        SettingRow {
            title: qsTr("Storage")
            subtitle: page.machine.diskTotal
                      ? qsTr("%1 used of %2").arg(page.size(page.machine.diskUsed, 1000)).arg(page.size(page.machine.diskTotal, 1000))
                      : ""

            Rectangle {
                Layout.preferredWidth: Ui.px(180)
                Layout.preferredHeight: Ui.px(6)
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

    Confirm {
        id: channel
        text: qsTr("This opens a terminal and updates the whole system from that channel.")
        acceptText: qsTr("Switch…")
    }
}
