import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A handful of choices side by side, one of them picked.
Rectangle {
    id: segments
    // [{ value, label }]
    property var options: []
    property var value
    property var asked
    readonly property var shown: asked === undefined ? value : asked
    signal picked(var value)

    implicitWidth: line.implicitWidth + 6
    implicitHeight: 34
    radius: Ui.round(9)
    color: Ui.track
    opacity: enabled ? 1 : 0.4

    onValueChanged: asked = undefined
    Connections {
        target: backend
        function onSettled() { segments.asked = undefined }
    }

    RowLayout {
        id: line
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: segments.options
            delegate: Rectangle {
                id: segment
                required property var modelData
                readonly property bool current: segments.shown === modelData.value
                Layout.preferredHeight: 28
                Layout.preferredWidth: Math.max(52, caption.implicitWidth + 24)
                radius: Ui.round(7)
                color: current ? theme.accent : area.containsMouse ? Ui.hover : "transparent"

                Label {
                    id: caption
                    anchors.centerIn: parent
                    text: segment.modelData.label
                    font.pixelSize: 13
                    font.weight: segment.current ? Font.DemiBold : Font.Normal
                    color: segment.current ? theme.accentForeground : Ui.fg
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: if (!segment.current) {
                        segments.asked = segment.modelData.value
                        segments.picked(segment.modelData.value)
                    }
                }
            }
        }
    }
}
