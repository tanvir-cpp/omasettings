import QtQuick
import QtQuick.Controls

// The app's button: quiet by default, filled with the accent when primary.
Rectangle {
    id: button
    property string text
    property bool primary: false
    property bool danger: false
    property bool busy: false
    signal clicked()

    implicitWidth: Math.max(64, caption.implicitWidth + 28)
    implicitHeight: 32
    radius: Ui.round(8)
    opacity: enabled && !busy ? 1 : 0.5
    color: primary ? (area.pressed ? Qt.darker(theme.accent, 1.12) : theme.accent)
                   : area.pressed ? Ui.press : area.containsMouse ? Ui.track : Ui.hover
    border.width: primary ? 0 : 1
    border.color: Ui.line

    Label {
        id: caption
        anchors.centerIn: parent
        text: button.text
        font.pixelSize: 13
        font.weight: Font.Medium
        color: button.primary ? theme.accentForeground : button.danger ? Ui.danger : Ui.strong
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: button.enabled && !button.busy
        onClicked: button.clicked()
    }
}
