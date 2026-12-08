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

    implicitWidth: 46
    implicitHeight: 26
    opacity: enabled ? 1 : 0.4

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
            width: 20
            height: 20
            y: 3
            x: toggle.shown !== toggle.flipped ? parent.width - width - 3 : 3
            radius: Ui.round(10)
            color: toggle.shown ? theme.background : Ui.strong
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        onClicked: {
            toggle.asked = !toggle.shown
            toggle.toggled(toggle.asked)
        }
    }
}
