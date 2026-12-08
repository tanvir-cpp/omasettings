import QtQuick
import QtQuick.Controls

// A slider that follows the system's value except while it is being dragged.
Slider {
    id: slide
    property real source: 0
    signal changed(real value)

    from: 0
    to: 100
    stepSize: 1
    implicitWidth: 220
    implicitHeight: 28
    opacity: enabled ? 1 : 0.4

    onSourceChanged: if (!pressed) value = source
    Component.onCompleted: value = source
    onMoved: changed(value)

    background: Rectangle {
        x: slide.leftPadding
        y: slide.topPadding + slide.availableHeight / 2 - height / 2
        width: slide.availableWidth
        height: 6
        radius: Ui.round(3)
        color: Ui.track

        // The filled part runs from the start of the track to the handle,
        // whichever side the language starts on.
        Rectangle {
            x: slide.mirrored ? parent.width - width : 0
            width: slide.position * parent.width
            height: parent.height
            radius: parent.radius
            color: theme.accent
        }
    }
    handle: Rectangle {
        x: slide.leftPadding + slide.visualPosition * (slide.availableWidth - width)
        y: slide.topPadding + slide.availableHeight / 2 - height / 2
        width: 18
        height: 18
        radius: Ui.round(9)
        color: Ui.strong
        border.color: theme.background
        border.width: 2
        scale: slide.pressed ? 1.12 : 1
        Behavior on scale { NumberAnimation { duration: 100 } }
    }
}
