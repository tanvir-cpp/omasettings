pragma Singleton
import QtQuick

// The colors and sizes every page shares, all derived from the Omarchy theme
// so a light theme, a dark one, and a rounded or sharp desktop each look meant.
QtObject {
    readonly property color fg: theme.foreground
    readonly property color strong: theme.colors.bright_foreground || theme.foreground
    readonly property color muted: Qt.rgba(fg.r, fg.g, fg.b, 0.62)
    readonly property color faint: Qt.rgba(fg.r, fg.g, fg.b, 0.38)
    readonly property color line: Qt.rgba(fg.r, fg.g, fg.b, theme.light ? 0.12 : 0.09)
    readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.06)
    readonly property color press: Qt.rgba(fg.r, fg.g, fg.b, 0.11)
    readonly property color track: Qt.rgba(fg.r, fg.g, fg.b, 0.16)
    // Cards sit a step above the window, the sidebar a step below it.
    readonly property color panel: theme.light ? Qt.lighter(theme.background, 1.04)
                                               : Qt.tint(theme.background, Qt.rgba(fg.r, fg.g, fg.b, 0.045))
    readonly property color sidebar: theme.light ? Qt.darker(theme.background, 1.035)
                                                 : Qt.darker(theme.background, 1.22)
    readonly property color danger: theme.colors.red || "#e5534b"
    readonly property color good: theme.colors.green || theme.accent

    readonly property int radius: theme.radius
    readonly property int small: Math.min(6, theme.radius)
    function round(size) { return Math.min(size, theme.radius) }

    function tint(name) { return theme.colors[name] || theme.accent }
}
