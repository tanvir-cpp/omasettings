pragma Singleton
import QtQuick

// The colors and sizes every page shares, all derived from the Omarchy theme
// so a light theme, a dark one, and a rounded or sharp desktop each look meant.
QtObject {
    readonly property color fg: theme.foreground
    readonly property color strong: theme.colors.bright_foreground || theme.foreground
    readonly property color muted: Qt.rgba(fg.r, fg.g, fg.b, 0.66)
    readonly property color faint: Qt.rgba(fg.r, fg.g, fg.b, 0.45)
    readonly property color line: Qt.rgba(fg.r, fg.g, fg.b, theme.light ? 0.12 : 0.09)
    readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.06)
    readonly property color press: Qt.rgba(fg.r, fg.g, fg.b, 0.11)
    readonly property color track: Qt.rgba(fg.r, fg.g, fg.b, 0.16)
    readonly property color tinted: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.14)
    // Cards sit a step above the window, the sidebar a step below it.
    readonly property color panel: theme.light ? Qt.lighter(theme.background, 1.04)
                                               : Qt.tint(theme.background, Qt.rgba(fg.r, fg.g, fg.b, 0.045))
    readonly property color sidebar: theme.light ? Qt.darker(theme.background, 1.035)
                                                 : Qt.darker(theme.background, 1.22)
    readonly property color danger: theme.colors.red || "#e5534b"

    readonly property int radius: theme.radius
    readonly property int small: Math.min(px(6), theme.radius)
    function round(size) { return Math.min(size, theme.radius) }

    // Sizes are written for Omarchy's own 12 px text and follow the size the
    // desktop is set to.
    function px(size) { return Math.round(size * theme.textSize / 12) }

    // What is being searched for. Rows that match it light up.
    property string query
    function matches(text) { return query !== "" && text.toLowerCase().indexOf(query) >= 0 }

    // Where the keyboard goes when nothing on the page has it.
    property Item home

    // The title of the row a control is in, to name it to a screen reader.
    function titleOf(item) {
        for (let at = item.parent; at; at = at.parent) {
            if (at.isSettingRow === true)
                return at.title
        }
        return ""
    }
}
