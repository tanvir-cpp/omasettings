import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// One setting: what it is on the leading side, its control on the trailing
// side, or underneath where the window is too narrow for both.
Item {
    id: row
    property string title
    property string subtitle
    property string icon
    property bool clickable: false
    property bool dimmed: false
    readonly property bool isSettingRow: true
    readonly property bool found: visible && !dimmed && Ui.matches(title)
    default property alias trailing: trail.data
    signal clicked()

    readonly property bool stacked: trail.implicitWidth > 0
        && width - 2 * Ui.px(18) - trail.implicitWidth - Ui.px(14) - (icon !== "" ? Ui.px(32) : 0)
           < Math.min(Ui.px(180), Math.max(words.advanceWidth, moreWords.advanceWidth))

    Layout.fillWidth: true
    implicitHeight: Math.max(Ui.px(56), grid.implicitHeight + Ui.px(24))

    activeFocusOnTab: clickable
    Keys.onSpacePressed: if (clickable) clicked()
    Keys.onReturnPressed: if (clickable) clicked()
    Accessible.role: clickable ? Accessible.Button : Accessible.StaticText
    Accessible.name: title
    Accessible.description: subtitle

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Ui.radius
        color: row.found ? Ui.tinted
               : !row.clickable ? "transparent" : tap.pressed ? Ui.press : tap.containsMouse ? Ui.hover : "transparent"
        border.color: theme.accent
        border.width: row.activeFocus ? 2 : 0
    }
    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: row.clickable
        hoverEnabled: row.clickable
        cursorShape: row.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: row.clicked()
    }

    // A hairline above every row but the first one in its card.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Ui.px(18)
        anchors.rightMargin: Ui.px(18)
        height: 1
        color: Ui.line
        visible: row.y > 0
    }

    // How wide the text would like to be, whatever room it gets.
    TextMetrics { id: words; text: row.title; font.pixelSize: Ui.px(14) }
    TextMetrics { id: moreWords; text: row.subtitle; font.pixelSize: Ui.px(12) }

    GridLayout {
        id: grid
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Ui.px(18)
        anchors.rightMargin: Ui.px(18)
        columnSpacing: Ui.px(14)
        rowSpacing: Ui.px(10)

        Icon {
            Layout.row: 0
            Layout.column: 0
            visible: row.icon !== ""
            name: row.icon
            color: Ui.muted
        }

        ColumnLayout {
            Layout.row: 0
            Layout.column: 1
            Layout.fillWidth: true
            spacing: 2
            opacity: row.dimmed ? 0.6 : 1

            Label {
                Layout.fillWidth: true
                text: row.title
                horizontalAlignment: Text.AlignLeft
                color: Ui.strong
                font.pixelSize: Ui.px(14)
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: row.subtitle
                horizontalAlignment: Text.AlignLeft
                color: Ui.muted
                font.pixelSize: Ui.px(12)
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }
        }

        RowLayout {
            id: trail
            Layout.row: row.stacked ? 1 : 0
            Layout.column: row.stacked ? 1 : 2
            // Never wider than its controls ask for, and narrower only where
            // it has the line to itself.
            Layout.fillWidth: row.stacked
            Layout.alignment: row.stacked ? Qt.AlignLeft : Qt.AlignRight
            Layout.maximumWidth: implicitWidth
            // Never by its width: what is in a hidden layout counts as hidden
            // too, so one that hid while empty could not come back.
            visible: children.length > 0
            spacing: Ui.px(10)
        }
    }
}
