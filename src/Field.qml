import QtQuick
import QtQuick.Controls

// A line to type in, drawn like the other controls rather than Material's
// own, whose fill and corners don't follow the theme.
TextInput {
    id: field
    property string placeholder

    topPadding: Ui.px(9)
    bottomPadding: Ui.px(9)
    leftPadding: Ui.px(12)
    rightPadding: Ui.px(12)
    verticalAlignment: TextInput.AlignVCenter
    horizontalAlignment: TextInput.AlignLeft
    color: Ui.strong
    selectionColor: theme.accent
    selectedTextColor: theme.accentForeground
    selectByMouse: true
    font.pixelSize: Ui.px(14)
    clip: true
    activeFocusOnTab: true
    Accessible.role: Accessible.EditableText
    Accessible.name: placeholder

    Rectangle {
        z: -1
        anchors.fill: parent
        radius: Ui.round(Ui.px(8))
        color: Ui.hover
        border.width: 1
        border.color: field.activeFocus ? theme.accent : Ui.line
    }
    Label {
        anchors.fill: parent
        leftPadding: field.leftPadding
        rightPadding: field.rightPadding
        visible: field.text === ""
        text: field.placeholder
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignLeft
        color: Ui.muted
        font: field.font
        elide: Text.ElideRight
    }
}
