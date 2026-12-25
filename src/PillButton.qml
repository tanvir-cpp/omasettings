import QtQuick
import QtQuick.Controls

// The app's button: quiet by default, filled with the accent when primary.
Rectangle {
    id: button
    property string text
    // An icon in place of the text, which then only names the button.
    property string icon
    property bool primary: false
    property bool danger: false
    property bool busy: false
    signal clicked()

    function press() {
        if (enabled && !busy)
            clicked()
    }

    implicitWidth: icon !== "" ? implicitHeight : Math.max(Ui.px(60), caption.implicitWidth + Ui.px(28))
    implicitHeight: Ui.px(32)
    radius: Ui.round(Ui.px(8))
    opacity: enabled && !busy ? 1 : 0.5
    color: primary ? (area.pressed ? Qt.darker(theme.accent, 1.12) : theme.accent)
                   : area.pressed ? Ui.track : area.containsMouse ? Ui.press : Ui.hover
    border.width: primary ? 0 : 1
    border.color: Ui.line

    activeFocusOnTab: true
    Keys.onSpacePressed: press()
    Keys.onReturnPressed: press()
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: press()

    Label {
        id: caption
        anchors.centerIn: parent
        visible: button.icon === ""
        text: button.text
        font.pixelSize: Ui.px(13)
        font.weight: Font.Medium
        color: button.primary ? theme.accentForeground : button.danger ? Ui.danger : Ui.strong
    }
    Icon {
        anchors.centerIn: parent
        name: button.icon
        size: Ui.px(16)
        color: Ui.strong
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: button.enabled && !button.busy
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
    FocusRing {}
}
