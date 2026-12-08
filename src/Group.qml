import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A titled card of rows.
ColumnLayout {
    id: group
    property string title
    property string note
    default property alias rows: body.data
    // Something small beside the title, such as a Scan button.
    property alias action: actionSlot.data

    Layout.fillWidth: true
    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        visible: group.title !== "" || actionSlot.children.length > 0
        spacing: 12

        Label {
            Layout.fillWidth: true
            text: group.title
            horizontalAlignment: Text.AlignLeft
            color: Ui.muted
            font.pixelSize: 12
            font.weight: Font.DemiBold
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 0.6
            elide: Text.ElideRight
        }
        RowLayout { id: actionSlot; spacing: 8 }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: body.implicitHeight
        color: Ui.panel
        radius: Ui.radius
        border.color: Ui.line
        border.width: 1

        ColumnLayout {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0
        }
    }

    Label {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        visible: text !== ""
        text: group.note
        horizontalAlignment: Text.AlignLeft
        color: Ui.faint
        font.pixelSize: 12
        wrapMode: Text.Wrap
    }
}
