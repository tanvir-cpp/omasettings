import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: qsTr("Default Apps")
    section: "apps"

    // An app that isn't installed yet says so, since picking it installs it.
    function choices(list) {
        const installed = backend.apps.installed
        return list.map(app => ({ value: app.value, label: app.label,
                                  detail: installed[app.value] === false ? qsTr("Installs first") : "" }))
    }

    Group {
        note: qsTr("Picking an app that isn't installed opens a terminal to install it.")

        SettingRow {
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
            title: qsTr("Text editor")
            subtitle: qsTr("Opens text and code files")

            Choice {
                value: backend.apps.editor
                options: page.choices([
                    { value: "plain", label: "Plain" },
                    { value: "code", label: "VS Code" },
                    { value: "cursor", label: "Grok Build" },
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
        SettingRow {
            title: qsTr("Coding agent")
            subtitle: qsTr("The one Omarchy opens")

            Choice {
                objectName: "agentChoice"
                placeholder: qsTr("None")
                value: backend.apps.agent
                options: [
                    { value: "claude", label: "Claude Code" },
                    { value: "codex", label: "Codex" },
                    { value: "opencode", label: "OpenCode" },
                    { value: "pi", label: "Pi" },
                    { value: "omp", label: "Oh My Pi" },
                    { value: "ori", label: "Ori" },
                    { value: "agy", label: "Antigravity" },
                    { value: "copilot", label: "GitHub Copilot" },
                    { value: "cursor-agent", label: "Cursor CLI" },
                    { value: "grok", label: "Grok" },
                    { value: "kimi", label: "Kimi" },
                    { value: "qwen", label: "Qwen Code" },
                    { value: "amp", label: "Amp" },
                    { value: "crush", label: "Crush" },
                    { value: "devin", label: "Devin CLI" },
                    { value: "dsh", label: "DeepSeek Harness" },
                    { value: "mcode", label: "MiniMax Code" },
                    { value: "muse", label: "Muse Code" },
                    { value: "freebuff", label: "Freebuff" },
                    { value: "kilo", label: "Kilo" },
                    { value: "hermes", label: "Hermes" },
                    { value: "openclaw", label: "OpenClaw" }
                ]
                onPicked: value => backend.run("apps.agent", [value])
            }
        }
        SettingRow {
            title: qsTr("Dictation")
            subtitle: qsTr("Turns speech into text")

            Choice {
                objectName: "dictationChoice"
                placeholder: qsTr("None")
                value: backend.apps.dictation
                options: [
                    { value: "hex", label: "Hex" },
                    { value: "superwhisper", label: "Superwhisper" },
                    { value: "voxtype", label: "Voxtype" }
                ]
                onPicked: value => backend.run("apps.dictation", [value])
            }
        }
    }
}
