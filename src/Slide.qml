import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A slider that follows the system's value except while it is being dragged.
Slider {
    id: slide
    property real source: 0
    signal changed(real value)

    from: 0
    to: 100
    stepSize: 1
    implicitWidth: Ui.px(210)
    implicitHeight: Ui.px(28)
    // Gives way to the controls beside it in a narrow window.
    Layout.fillWidth: true
    Layout.minimumWidth: Ui.px(100)
    Layout.maximumWidth: implicitWidth
    opacity: enabled ? 1 : 0.4
    // Only from the keyboard, or a drag would leave the ring behind.
    focusPolicy: Qt.TabFocus
    Accessible.name: Ui.titleOf(slide)

    onSourceChanged: if (!pressed) value = source
    Component.onCompleted: value = source
    onMoved: changed(value)

    background: Rectangle {
        x: slide.leftPadding
        y: slide.topPadding + slide.availableHeight / 2 - height / 2
        width: slide.availableWidth
        height: Ui.px(6)
        radius: Ui.round(height / 2)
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
        width: Ui.px(18)
        height: width
        radius: Ui.round(width / 2)
        color: Ui.strong
        border.color: theme.background
        border.width: 2
        scale: slide.pressed ? 1.12 : 1
        Behavior on scale { NumberAnimation { duration: 100 } }
        FocusRing { shown: slide.activeFocus }
    }
}
