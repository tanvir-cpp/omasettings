import QtQuick

// A line icon drawn from a path, in whatever color it is given. The paths are
// this app's own, on a 24 by 24 grid.
Item {
    id: icon
    property string name
    property color color: Ui.fg
    property int size: Ui.px(18)
    property real weight: 1.8

    readonly property var paths: ({
        "wifi": "M2.5 9a14 14 0 0 1 19 0M5.8 12.6a9.2 9.2 0 0 1 12.4 0M9 16.1a4.6 4.6 0 0 1 6 0M12 19.6h.01",
        "bluetooth": "M7 7.5l10 9-5 4.5V3l5 4.5-10 9",
        "display": "M3 4.5h18v11.5H3zM8.5 20h7M12 16v4",
        "sound": "M11 5.5L6.5 9H3.5v6h3l4.5 3.5zM15.3 9a4.4 4.4 0 0 1 0 6M18.2 6.2a8.4 8.4 0 0 1 0 11.6",
        "muted": "M11 5.5L6.5 9H3.5v6h3l4.5 3.5zM15.5 9.5l5 5M20.5 9.5l-5 5",
        "mic": "M12 3.5a2.8 2.8 0 0 0-2.8 2.8v4.9a2.8 2.8 0 0 0 5.6 0V6.3A2.8 2.8 0 0 0 12 3.5zM6.3 11a5.7 5.7 0 0 0 11.4 0M12 16.8v3.7",
        "appearance": "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M12 3v18M12 8h7.9M12 12h9M12 16h7.9",
        "desktop": "M3 4.5h18v15H3zM7.5 15.5h9",
        "power": "M13 2.5L4.5 13.5h6.5l-1 8 8.5-11h-6.5z",
        "input": "M2.5 6.5h19v11h-19zM6.5 10.3h.01M10.2 10.3h.01M13.8 10.3h.01M17.5 10.3h.01M7.5 14h9",
        "apps": "M4 4h6.5v6.5H4zM13.5 4H20v6.5h-6.5zM4 13.5h6.5V20H4zM13.5 13.5H20V20h-6.5z",
        "region": "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M3 12h18M12 3a13.5 13.5 0 0 1 0 18M12 3a13.5 13.5 0 0 0 0 18",
        "about": "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M12 11v5.5M12 7.6h.01",
        "search": "M10.8 4a6.8 6.8 0 1 0 0 13.6a6.8 6.8 0 1 0 0-13.6M20 20l-4.3-4.3",
        "check": "M5 12.6l4.4 4.4L19 7.4",
        "down": "M6.5 9.5l5.5 5.5 5.5-5.5",
        "lock": "M6.5 11h11v8.5h-11zM8.8 11V7.7a3.2 3.2 0 0 1 6.4 0V11",
        "ethernet": "M5 4h14v9H5zM9 13v4h6v-4M12 17v3.5",
        "refresh": "M19.5 12a7.5 7.5 0 1 1-2.2-5.3L19.5 9M19.5 4.5V9H15",
        "security": "M12 3l7.5 2.8v5.4c0 4.6-3.1 8-7.5 9.8-4.4-1.8-7.5-5.2-7.5-9.8V5.8zM9 12l2.2 2.2L15.2 10",
        "eye": "M2.5 12S6 5.8 12 5.8 21.5 12 21.5 12 18 18.2 12 18.2 2.5 12 2.5 12zM12 9.4a2.6 2.6 0 1 0 0 5.2a2.6 2.6 0 1 0 0-5.2",
        "video": "M9 6.5v11l9-5.5z"
    })

    implicitWidth: size
    implicitHeight: size

    // SVG has no color with alpha in it, so the alpha is the image's own.
    readonly property string stroke: Qt.rgba(color.r, color.g, color.b, 1).toString()

    Image {
        anchors.fill: parent
        opacity: icon.color.a
        sourceSize.width: icon.size * Screen.devicePixelRatio
        sourceSize.height: icon.size * Screen.devicePixelRatio
        source: icon.paths[icon.name] ? "data:image/svg+xml," + encodeURIComponent(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + icon.stroke
            + '" stroke-width="' + icon.weight + '" stroke-linecap="round" stroke-linejoin="round"><path d="'
            + icon.paths[icon.name] + '"/></svg>') : ""
    }
}
