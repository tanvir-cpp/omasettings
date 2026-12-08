import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// One setting: what it is on the leading side, its control on the trailing side.
Item {
    id: row
    property string title
    property string subtitle
    property string icon
    property color tile: theme.accent
    property bool clickable: false
    property bool dimmed: false
    default property alias trailing: trail.data
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: Math.max(58, labels.implicitHeight + 26)

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Ui.radius
        visible: row.clickable
        color: tap.pressed ? Ui.press : tap.containsMouse ? Ui.hover : "transparent"
    }
    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: row.clickable
        hoverEnabled: row.clickable
        onClicked: row.clicked()
    }

    // A hairline above every row but the first one in its card.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        height: 1
        color: Ui.line
        visible: row.y > 0
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 14

        Rectangle {
            visible: row.icon !== ""
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            radius: Ui.round(8)
            color: Qt.rgba(row.tile.r, row.tile.g, row.tile.b, 0.16)

            Icon {
                anchors.centerIn: parent
                name: row.icon
                color: row.tile
                size: 17
            }
        }

        ColumnLayout {
            id: labels
            Layout.fillWidth: true
            spacing: 2
            opacity: row.dimmed ? 0.5 : 1

            Label {
                Layout.fillWidth: true
                text: row.title
                horizontalAlignment: Text.AlignLeft
                color: Ui.strong
                font.pixelSize: 14
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: row.subtitle
                horizontalAlignment: Text.AlignLeft
                color: Ui.muted
                font.pixelSize: 12
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }

        RowLayout {
            id: trail
            spacing: 10
        }
    }
}
