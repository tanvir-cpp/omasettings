import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Wi-Fi & Network")

    readonly property var wifi: backend.network.wifi
    readonly property bool available: wifi.available === true
    readonly property bool on: wifi.radio === "on"

    function busy(key) { return backend.busy.indexOf(key) >= 0 }
    function join(ssid, known, security) {
        if (known || !security)
            backend.run("network.connect", [ssid])
        else
            passwordDialog.ask(ssid)
    }

    Group {
        SettingRow {
            icon: "wifi"
            tile: Ui.tint("blue")
            title: qsTr("Wi-Fi")
            subtitle: !backend.network.loaded ? ""
                      : !page.available ? qsTr("This computer has no Wi-Fi adapter")
                      : !page.on ? qsTr("Off")
                      : page.wifi.connected ? qsTr("Connected to %1").arg(page.wifi.ssid)
                      : qsTr("Not connected")

            Toggle {
                objectName: "wifiToggle"
                enabled: page.available
                checked: page.on
                onToggled: value => backend.run("network.wifi", [value])
            }
        }
    }

    Group {
        title: qsTr("This connection")
        visible: page.on && page.wifi.connected === true

        SettingRow {
            title: qsTr("Signal")
            subtitle: page.wifi.band ? qsTr("%1 GHz band").arg(page.wifi.band) : ""
            Label { text: qsTr("%1%").arg(page.wifi.signal || 0); color: Ui.muted }
        }
        SettingRow {
            title: qsTr("IP address")
            Label { text: page.wifi.ip || "—"; color: Ui.muted }
        }
        SettingRow {
            title: qsTr("Router")
            Label { text: page.wifi.gateway || "—"; color: Ui.muted }
        }
        SettingRow {
            title: qsTr("Speed")
            Label { text: page.wifi.bitrate || "—"; color: Ui.muted }
        }
    }

    Group {
        title: qsTr("Networks")
        visible: page.on
        action: PillButton {
            objectName: "scanWifi"
            text: page.busy("network.scan") ? qsTr("Scanning…") : qsTr("Scan")
            busy: page.busy("network.scan")
            onClicked: backend.run("network.scan")
        }

        Repeater {
            model: backend.network.networks
            delegate: SettingRow {
                id: network
                required property var modelData
                readonly property bool joining: page.busy("network.connect:" + modelData.ssid)
                title: modelData.ssid
                subtitle: modelData.connected ? qsTr("Connected")
                          : modelData.known ? qsTr("Saved")
                          : modelData.security ? qsTr("Secured") : qsTr("Open")

                Icon {
                    name: "lock"
                    size: 15
                    color: Ui.faint
                    visible: !!network.modelData.security
                }
                // Four bars for the signal.
                Row {
                    spacing: 2
                    Repeater {
                        model: 4
                        Rectangle {
                            required property int index
                            width: 3
                            height: 5 + index * 3
                            y: 14 - height
                            radius: Ui.round(1)
                            color: network.modelData.signal > index * 25 ? Ui.strong : Ui.track
                        }
                    }
                }
                PillButton {
                    visible: network.modelData.known && !network.modelData.connected
                    text: qsTr("Forget")
                    danger: true
                    busy: page.busy("network.forget:" + network.modelData.ssid)
                    onClicked: backend.run("network.forget", [network.modelData.ssid])
                }
                PillButton {
                    text: network.modelData.connected ? qsTr("Disconnect")
                          : network.joining ? qsTr("Joining…") : qsTr("Join")
                    primary: !network.modelData.connected
                    busy: network.joining || page.busy("network.disconnect")
                    onClicked: network.modelData.connected
                               ? backend.run("network.disconnect")
                               : page.join(network.modelData.ssid, network.modelData.known, network.modelData.security)
                }
            }
        }
        SettingRow {
            visible: backend.network.networks.length === 0
            dimmed: true
            title: backend.network.loaded ? qsTr("No networks in range") : qsTr("Looking for networks…")
        }
    }

    Group {
        title: qsTr("Ethernet")
        visible: backend.network.ethernet.length > 0

        Repeater {
            model: backend.network.ethernet
            delegate: SettingRow {
                required property var modelData
                icon: "ethernet"
                tile: Ui.tint("green")
                title: modelData.device || qsTr("Ethernet")
                subtitle: modelData.carrier ? (modelData.ip || qsTr("Connected")) : qsTr("Cable unplugged")
                Label { text: modelData.speed ? String(modelData.speed) : ""; color: Ui.muted }
            }
        }
    }

    Group {
        title: qsTr("DNS")
        note: qsTr("Changing the DNS provider opens a terminal that asks for your password.")

        SettingRow {
            title: qsTr("DNS provider")
            subtitle: qsTr("Who turns names like omarchy.org into addresses")

            Choice {
                objectName: "dnsChoice"
                value: backend.network.dns
                options: [
                    { value: "DHCP", label: qsTr("Automatic") },
                    { value: "Cloudflare", label: "Cloudflare" },
                    { value: "Google", label: "Google" },
                    { value: "AliDNS", label: "AliDNS" }
                ]
                onPicked: value => backend.run("network.dns", [value])
            }
        }
    }

    Dialog {
        id: passwordDialog
        objectName: "passwordDialog"
        property string ssid
        function ask(name) { ssid = name; open() }

        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        padding: 24
        Material.roundedScale: theme.radius
        background: Rectangle {
            color: Ui.panel
            border.color: Ui.line
            radius: theme.radius
        }
        onOpened: { passwordField.text = ""; passwordField.forceActiveFocus() }
        onAccepted: if (passwordField.text !== "")
            backend.run("network.connect", [ssid, passwordField.text])

        contentItem: ColumnLayout {
            spacing: 18
            LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
            LayoutMirroring.childrenInherit: true

            Label {
                Layout.fillWidth: true
                text: qsTr("Join %1").arg(passwordDialog.ssid)
                color: Ui.strong
                font.pixelSize: 18
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            TextField {
                id: passwordField
                objectName: "passwordField"
                implicitWidth: 340
                Layout.fillWidth: true
                placeholderText: qsTr("Password")
                echoMode: TextInput.Password
                Material.roundedScale: theme.radius
                onAccepted: passwordDialog.accept()
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Item { Layout.fillWidth: true }
                PillButton { text: qsTr("Cancel"); onClicked: passwordDialog.reject() }
                PillButton {
                    text: qsTr("Join")
                    primary: true
                    enabled: passwordField.text !== ""
                    onClicked: passwordDialog.accept()
                }
            }
        }
    }
}
