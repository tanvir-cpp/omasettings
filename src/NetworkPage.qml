import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Wi-Fi & Network")
    section: "network"

    readonly property var wifi: backend.network.wifi
    readonly property bool available: wifi.available === true
    readonly property bool on: wifi.radio === "on"
    readonly property var band: backend.network.band
    // A street's worth of networks would push everything else off the page.
    property bool all: false
    readonly property int few: 6
    readonly property var networks: all ? backend.network.networks : backend.network.networks.slice(0, few)

    function busy(key) { return backend.busy.indexOf(key) >= 0 }
    function join(ssid, known, security) {
        if (known || !security)
            backend.run("network.connect", [ssid])
        else
            passwordDialog.ask(ssid)
    }

    Group {
        SettingRow {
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
            Value { text: qsTr("%1%").arg(page.wifi.signal || 0) }
        }
        SettingRow {
            // Only worth showing where there is a band to choose, or one to let go of.
            visible: (page.band.available || []).length > 1 || (page.band.selected || "auto") !== "auto"
            title: qsTr("Wi-Fi band")
            subtitle: qsTr("Hold this network to one band, or let it choose")

            Segments {
                objectName: "band"
                enabled: !page.busy("network.band")
                value: page.band.selected || "auto"
                options: [{ value: "auto", label: qsTr("Automatic") }].concat(
                    (page.band.available || []).map(band => ({ value: String(band), label: qsTr("%1 GHz").arg(band) })))
                onPicked: value => backend.run("network.band", [value])
            }
        }
        SettingRow {
            title: qsTr("IP address")
            Value { text: page.wifi.ip || "—" }
        }
        SettingRow {
            title: qsTr("Router")
            Value { text: page.wifi.gateway || "—" }
        }
        SettingRow {
            title: qsTr("Speed")
            Value { text: page.wifi.bitrate || "—" }
        }
        SettingRow {
            title: qsTr("Share this network")
            subtitle: qsTr("A code another device can scan to join")
            PillButton { objectName: "qr"; text: qsTr("Show code"); onClicked: backend.run("network.qr") }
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
            model: page.networks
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
                    size: Ui.px(15)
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
                            width: Ui.px(3)
                            height: Ui.px(5 + index * 3)
                            y: Ui.px(14) - height
                            radius: Ui.round(1)
                            color: network.modelData.signal > index * 25 ? Ui.strong : Ui.track
                        }
                    }
                }
                PillButton {
                    visible: network.modelData.known === true
                    text: qsTr("Forget…")
                    danger: true
                    busy: page.busy("network.forget:" + network.modelData.ssid)
                    onClicked: {
                        forget.heading = qsTr("Forget %1?").arg(network.modelData.ssid)
                        forget.ask("network.forget", [network.modelData.ssid])
                    }
                }
                PillButton {
                    text: network.modelData.connected ? qsTr("Disconnect")
                          : network.joining ? qsTr("Joining…") : qsTr("Join")
                    busy: network.joining || page.busy("network.disconnect")
                    onClicked: network.modelData.connected
                               ? backend.run("network.disconnect")
                               : page.join(network.modelData.ssid, network.modelData.known, network.modelData.security)
                }
            }
        }
        SettingRow {
            objectName: "allNetworks"
            visible: backend.network.networks.length > page.few
            clickable: true
            title: page.all ? qsTr("Show fewer") : qsTr("Show all %1").arg(backend.network.networks.length)
            onClicked: page.all = !page.all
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
                title: modelData.device || qsTr("Ethernet")
                subtitle: modelData.carrier ? (modelData.ip || qsTr("Connected")) : qsTr("Cable unplugged")
                Value { text: modelData.speed ? String(modelData.speed) : "" }
            }
        }
    }

    Group {
        title: qsTr("DNS")
        note: qsTr("Using your own servers opens a terminal to type them in.")

        SettingRow {
            title: qsTr("DNS provider")
            subtitle: qsTr("Who turns names like omarchy.org into addresses")

            Choice {
                objectName: "dnsChoice"
                enabled: !page.busy("network.dns")
                value: backend.network.dns
                // The ones Omarchy offers where this machine was set up.
                options: [{ value: "DHCP", label: qsTr("Automatic") }].concat(
                    backend.network.region === "cn"
                        ? [{ value: "AliDNS", label: "AliDNS" }]
                        : [{ value: "Cloudflare", label: "Cloudflare" }, { value: "Google", label: "Google" }],
                    [{ value: "Custom", label: qsTr("Your own…"), again: true }])
                onPicked: value => backend.run("network.dns", [value])
            }
        }
    }

    Confirm {
        id: forget
        text: qsTr("Joining it again will need its password.")
        acceptText: qsTr("Forget")
        danger: true
    }

    Sheet {
        id: passwordDialog
        objectName: "passwordDialog"
        property string ssid
        function ask(name) {
            ssid = name
            passwordField.text = ""
            passwordField.seen = false
            open()
        }
        heading: qsTr("Join %1").arg(ssid)
        acceptText: qsTr("Join")
        acceptable: passwordField.text !== ""
        field: passwordField
        onAccepted: backend.run("network.connect", [ssid, passwordField.text])

        RowLayout {
            Layout.fillWidth: true
            spacing: Ui.px(8)

            Field {
                id: passwordField
                objectName: "passwordField"
                property bool seen: false
                Layout.fillWidth: true
                placeholder: qsTr("Password")
                echoMode: seen ? TextInput.Normal : TextInput.Password
                onAccepted: if (text !== "") passwordDialog.accept()
            }
            PillButton {
                objectName: "showPassword"
                icon: "eye"
                text: passwordField.seen ? qsTr("Hide the password") : qsTr("Show the password")
                onClicked: passwordField.seen = !passwordField.seen
            }
        }
    }
}
