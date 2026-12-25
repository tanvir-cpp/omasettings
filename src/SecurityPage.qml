import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Security")
    section: "security"

    Group {
        title: qsTr("Signing in")
        note: qsTr("These finish in a terminal, which asks for your password.")

        SettingRow {
            title: qsTr("Password")
            subtitle: qsTr("For your login and the encrypted system disk together")
            PillButton { objectName: "password"; text: qsTr("Change…"); onClicked: backend.run("security.password") }
        }
        SettingRow {
            visible: backend.security.fingerprint || backend.security.fingerprintSet
            title: qsTr("Fingerprint")
            subtitle: backend.security.fingerprintSet ? qsTr("Set up") : qsTr("Unlock, and approve changes, with a finger")

            PillButton {
                visible: backend.security.fingerprintSet
                text: qsTr("Remove…")
                danger: true
                onClicked: backend.run("security.removeFingerprint")
            }
            PillButton {
                objectName: "fingerprint"
                text: backend.security.fingerprintSet ? qsTr("Change…") : qsTr("Set up…")
                onClicked: backend.run("security.fingerprint")
            }
        }
        SettingRow {
            title: qsTr("Security key")
            subtitle: backend.security.fido2 ? qsTr("Set up") : qsTr("Approve changes with a FIDO2 key")

            PillButton {
                objectName: "fido2"
                text: backend.security.fido2 ? qsTr("Remove…") : qsTr("Set up…")
                danger: backend.security.fido2
                onClicked: backend.run(backend.security.fido2 ? "security.removeFido2" : "security.fido2")
            }
        }
    }

    Group {
        title: qsTr("SSH")

        SettingRow {
            title: qsTr("Remote login")
            subtitle: backend.security.sshd ? qsTr("On: other computers can sign in to this one")
                                            : qsTr("Off: no other computer can sign in to this one")

            PillButton {
                objectName: "sshd"
                text: backend.security.sshd ? qsTr("Turn off…") : qsTr("Turn on…")
                danger: backend.security.sshd
                onClicked: backend.run("security.sshd", [!backend.security.sshd])
            }
        }
        SettingRow {
            title: qsTr("SSH agent")
            subtitle: qsTr("Asks for a key's passphrase once, then remembers it")

            PillButton {
                objectName: "sshAgent"
                text: backend.security.sshAgent ? qsTr("Turn off…") : qsTr("Turn on…")
                onClicked: backend.run("security.sshAgent", [!backend.security.sshAgent])
            }
        }
    }
}
