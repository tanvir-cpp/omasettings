import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// One page of settings: a title, then groups, scrolling when they don't fit.
Flickable {
    id: page
    property string title
    property string subtitle
    default property alias content: column.data

    contentWidth: width
    contentHeight: column.implicitHeight + 72
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

    ColumnLayout {
        id: column
        y: 36
        // Wide windows keep the rows a readable length instead of stretching them.
        width: Math.min(page.width - 72, 760)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 24

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Label {
                Layout.fillWidth: true
                text: page.title
                horizontalAlignment: Text.AlignLeft
                color: Ui.strong
                font.pixelSize: 26
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: page.subtitle
                horizontalAlignment: Text.AlignLeft
                color: Ui.muted
                wrapMode: Text.Wrap
            }
        }
    }
}
