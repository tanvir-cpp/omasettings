import QtQuick

// An on/off switch. It shows what was asked for at once, and goes back to
// what the system says once the change has landed.
Item {
    id: toggle
    property bool checked: false
    property var asked
    readonly property bool shown: asked === undefined ? checked : asked
    signal toggled(bool value)

    // On is toward the end of the line, which is the left in a right-to-left language.
    readonly property bool flipped: Qt.application.layoutDirection === Qt.RightToLeft

    function flip() {
        asked = !shown
        toggled(asked)
    }

    implicitWidth: Ui.px(44)
    implicitHeight: Ui.px(24)
    opacity: enabled ? 1 : 0.4

    activeFocusOnTab: true
    Keys.onSpacePressed: flip()
    Keys.onReturnPressed: flip()
    Accessible.role: Accessible.CheckBox
    Accessible.name: Ui.titleOf(toggle)
    Accessible.checked: shown
    Accessible.onPressAction: flip()

    onCheckedChanged: asked = undefined
    Connections {
        target: backend
        function onSettled() { toggle.asked = undefined }
    }

    Rectangle {
        anchors.fill: parent
        radius: Ui.round(height / 2)
        color: toggle.shown ? theme.accent : Ui.track
        Behavior on color { ColorAnimation { duration: 140 } }

        Rectangle {
            width: height
            height: parent.height - 6
            y: 3
            x: toggle.shown !== toggle.flipped ? parent.width - width - 3 : 3
            radius: Ui.round(height / 2)
            color: toggle.shown ? theme.accentForeground : Ui.strong
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        FocusRing { shown: toggle.activeFocus }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: toggle.flip()
    }
}
