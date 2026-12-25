import QtQuick

// Shows which control the keyboard is on. Nothing takes the keyboard on a
// click, so the ring is only ever seen by someone using the keys.
Rectangle {
    property bool shown: parent.activeFocus
    // Loosely typed, since not everything it goes around has corners.
    readonly property var around: parent

    anchors.fill: parent
    anchors.margins: -3
    visible: shown
    color: "transparent"
    radius: around.radius > 0 ? around.radius + 3 : 0
    border.color: theme.accent
    border.width: 2
}
