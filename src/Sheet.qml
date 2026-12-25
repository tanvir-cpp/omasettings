import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// A question over the page. Escape, or closing it any other way, is the
// answer that changes nothing.
Dialog {
    id: sheet
    property string heading
    property string text
    property string acceptText
    property string rejectText: qsTr("Cancel")
    property bool danger: false
    property bool acceptable: true
    // What takes the keyboard on opening; without one, a button.
    property Item field
    default property alias extra: slot.data

    parent: Overlay.overlay
    anchors.centerIn: parent
    modal: true
    focus: true
    padding: Ui.px(24)
    // Material dims a dark window with white, which washes it out.
    Overlay.modal: Rectangle {
        color: Qt.rgba(0, 0, 0, 0.5)
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }
    Material.roundedScale: theme.radius
    background: Rectangle {
        color: Ui.panel
        border.color: Ui.line
        radius: theme.radius
    }
    onOpened: (field || (danger ? no : yes)).forceActiveFocus()
    onClosed: if (Ui.home) Ui.home.forceActiveFocus()

    contentItem: ColumnLayout {
        spacing: Ui.px(16)
        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true

        Label {
            Layout.fillWidth: true
            Layout.preferredWidth: Ui.px(360)
            text: sheet.heading
            horizontalAlignment: Text.AlignLeft
            color: Ui.strong
            font.pixelSize: Ui.px(18)
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
        }
        Label {
            Layout.fillWidth: true
            Layout.preferredWidth: Ui.px(360)
            visible: text !== ""
            text: sheet.text
            horizontalAlignment: Text.AlignLeft
            color: Ui.muted
            font.pixelSize: Ui.px(13)
            wrapMode: Text.Wrap
        }
        ColumnLayout {
            id: slot
            Layout.fillWidth: true
            visible: children.length > 0
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Ui.px(10)
            Item { Layout.fillWidth: true }
            PillButton { id: no; objectName: "sheetNo"; text: sheet.rejectText; onClicked: sheet.reject() }
            PillButton {
                id: yes
                objectName: "sheetYes"
                text: sheet.acceptText
                primary: !sheet.danger
                danger: sheet.danger
                enabled: sheet.acceptable
                onClicked: sheet.accept()
            }
        }
    }
}
