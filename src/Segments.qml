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

    function pick(wanted) {
        if (wanted === shown)
            return
        asked = wanted
        picked(wanted)
    }
    // The next one along from what is picked, in the direction it is drawn.
    function step(by) {
        const at = options.findIndex(option => option.value === shown)
        const to = at + (Qt.application.layoutDirection === Qt.RightToLeft ? -by : by)
        if (at < 0)
            pick(options[0].value)
        else if (to >= 0 && to < options.length)
            pick(options[to].value)
    }

    implicitWidth: line.implicitWidth + 6
    implicitHeight: Ui.px(28) + 6
    radius: Ui.round(Ui.px(9))
    color: Ui.hover
    border.color: Ui.line
    opacity: enabled ? 1 : 0.4

    activeFocusOnTab: options.length > 0
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Accessible.role: Accessible.PageTabList
    Accessible.name: Ui.titleOf(segments)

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
                Layout.preferredHeight: Ui.px(28)
                Layout.preferredWidth: Math.max(Ui.px(48), caption.implicitWidth + Ui.px(22))
                radius: Ui.round(Ui.px(7))
                color: current ? theme.accent : area.containsMouse ? Ui.press : "transparent"
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.label
                Accessible.selected: current

                Label {
                    id: caption
                    anchors.centerIn: parent
                    text: segment.modelData.label
                    font.pixelSize: Ui.px(13)
                    font.weight: segment.current ? Font.DemiBold : Font.Normal
                    color: segment.current ? theme.accentForeground : Ui.fg
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: segments.pick(segment.modelData.value)
                }
            }
        }
    }
    FocusRing {}
}
