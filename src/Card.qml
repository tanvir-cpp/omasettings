import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A picture to pick, with its name under it.
Rectangle {
    id: card
    property string title
    property string picture
    property bool current: false
    property bool locked: false
    property color backdrop: Ui.track
    // Shown in the picture's place while there is none.
    default property alias stand: standIn.data
    signal clicked()

    Layout.fillWidth: true
    Layout.preferredHeight: width * 0.56 + Ui.px(38)
    radius: Ui.radius
    color: area.containsMouse && !current ? Ui.press : Ui.panel
    border.width: current ? 2 : 1
    border.color: current ? theme.accent : Ui.line

    function press() {
        if (!current && !locked)
            clicked()
    }
    activeFocusOnTab: true
    Keys.onSpacePressed: press()
    Keys.onReturnPressed: press()
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.selected: current

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 6
        height: parent.height - Ui.px(38) - 6
        radius: Ui.round(Math.max(0, Ui.radius - 4))
        color: card.backdrop
        clip: true

        Item {
            id: standIn
            anchors.fill: parent
            visible: image.status !== Image.Ready
        }
        Image {
            id: image
            anchors.fill: parent
            source: card.picture
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 480
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }
    }
    RowLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Ui.px(12)
        anchors.rightMargin: Ui.px(12)
        height: Ui.px(38)
        spacing: Ui.px(8)

        Label {
            Layout.fillWidth: true
            text: card.title
            horizontalAlignment: Text.AlignLeft
            color: Ui.strong
            font.pixelSize: Ui.px(13)
            font.weight: card.current ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }
        Icon { name: "check"; size: Ui.px(15); color: theme.accent; visible: card.current }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: !card.locked
        cursorShape: card.current ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: card.press()
    }
    FocusRing {}
}
