import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Default Apps")

    // An app that isn't installed yet says so, since picking it installs it.
    function choices(list) {
        const installed = backend.apps.installed
        return list.map(app => ({ value: app.value, label: app.label,
                                  detail: installed[app.value] === false ? qsTr("Installs first") : "" }))
    }

    Group {
        note: qsTr("Picking an app that isn't installed opens a terminal to install it.")

        SettingRow {
            icon: "region"
            tile: Ui.tint("blue")
            title: qsTr("Web browser")
            subtitle: qsTr("Opens links")

            Choice {
                objectName: "browserChoice"
                value: backend.apps.browser
                options: page.choices([
                    { value: "chromium", label: "Chromium" },
                    { value: "chrome", label: "Chrome" },
                    { value: "brave", label: "Brave" },
                    { value: "brave-origin", label: "Brave Origin" },
                    { value: "edge", label: "Edge" },
                    { value: "firefox", label: "Firefox" },
                    { value: "zen", label: "Zen" },
                    { value: "ladybird", label: "Ladybird" }
                ])
                onPicked: value => backend.run("apps.browser", [value])
            }
        }
        SettingRow {
            icon: "desktop"
            tile: Ui.tint("green")
            title: qsTr("Terminal")
            subtitle: qsTr("Opens with Super + Return")

            Choice {
                value: backend.apps.terminal
                options: page.choices([
                    { value: "alacritty", label: "Alacritty" },
                    { value: "foot", label: "Foot" },
                    { value: "ghostty", label: "Ghostty" },
                    { value: "kitty", label: "Kitty" }
                ])
                onPicked: value => backend.run("apps.terminal", [value])
            }
        }
        SettingRow {
            icon: "input"
            tile: Ui.tint("magenta")
            title: qsTr("Text editor")
            subtitle: qsTr("Opens text and code files")

            Choice {
                value: backend.apps.editor
                options: page.choices([
                    { value: "plain", label: "Plain" },
                    { value: "code", label: "VS Code" },
                    { value: "cursor", label: "Cursor" },
                    { value: "zed", label: "Zed" },
                    { value: "sublime_text", label: "Sublime Text" },
                    { value: "helix", label: "Helix" },
                    { value: "vim", label: "Vim" },
                    { value: "emacs", label: "Emacs" },
                    { value: "nvim", label: "Neovim" }
                ])
                onPicked: value => backend.run("apps.editor", [value])
            }
        }
    }
}
