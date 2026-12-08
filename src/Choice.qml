import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// One value picked from a list. Long lists get a field to search them with.
Rectangle {
    id: choice
    // [{ value, label, detail }]
    property var options: []
    property var value
    property var asked
    property string placeholder
    readonly property var shown: asked === undefined ? value : asked
    readonly property bool searchable: options.length > 10
    readonly property alias opened: menu.opened
    // Still true while the list fades out, when it still has the keyboard.
    readonly property alias showing: menu.visible
    signal picked(var value)

    function labelFor(wanted) {
        for (let i = 0; i < options.length; ++i) {
            if (options[i].value === wanted)
                return options[i].label
        }
        return wanted ? String(wanted) : placeholder
    }
    function open() { menu.open() }

    implicitWidth: Math.min(300, Math.max(140, current.implicitWidth + 64))
    implicitHeight: 34
    radius: Ui.round(8)
    color: area.pressed || menu.opened ? Ui.press : area.containsMouse ? Ui.track : Ui.hover
    border.color: Ui.line
    border.width: 1
    opacity: enabled ? 1 : 0.4

    onValueChanged: asked = undefined
    Connections {
        target: backend
        function onSettled() { choice.asked = undefined }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 10
        spacing: 8

        Label {
            id: current
            Layout.fillWidth: true
            text: choice.labelFor(choice.shown)
            color: Ui.strong
            font.pixelSize: 13
            elide: Text.ElideRight
        }
        Icon { name: "down"; size: 14; color: Ui.muted }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: menu.open()
    }

    Popup {
        id: menu
        y: choice.height + 4
        x: choice.width - width
        width: Math.max(choice.width, 280)
        padding: 6
        focus: true
        Material.roundedScale: theme.radius
        background: Rectangle {
            color: Ui.panel
            border.color: Ui.line
            radius: Ui.radius
        }
        // The keyboard goes back to the window, so its shortcuts work again.
        onClosed: choice.forceActiveFocus()
        onOpened: {
            filter.text = ""
            if (choice.searchable)
                filter.forceActiveFocus()
        }

        contentItem: ColumnLayout {
            spacing: 6
            LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
            LayoutMirroring.childrenInherit: true

            TextField {
                id: filter
                objectName: "choiceFilter"
                Layout.fillWidth: true
                visible: choice.searchable
                placeholderText: qsTr("Search")
                Material.roundedScale: theme.radius
                Material.containerStyle: Material.Filled
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 320)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                model: {
                    const wanted = filter.text.trim().toLowerCase()
                    if (wanted === "")
                        return choice.options
                    return choice.options.filter(option =>
                        (option.label + " " + (option.detail || "") + " " + option.value).toLowerCase().indexOf(wanted) >= 0)
                }
                delegate: Rectangle {
                    id: entry
                    required property var modelData
                    objectName: "choiceEntry-" + modelData.value
                    readonly property bool current: choice.shown === modelData.value
                    width: ListView.view.width
                    height: 38
                    radius: Ui.small
                    color: pick.containsMouse ? Ui.hover : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Label {
                            text: entry.modelData.label
                            horizontalAlignment: Text.AlignLeft
                            color: Ui.strong
                            font.pixelSize: 13
                            font.weight: entry.current ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                            Layout.maximumWidth: entry.width * 0.6
                        }
                        Label {
                            Layout.fillWidth: true
                            text: entry.modelData.detail || ""
                            color: Ui.muted
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                        Icon {
                            name: "check"
                            size: 15
                            color: theme.accent
                            visible: entry.current
                        }
                    }
                    MouseArea {
                        id: pick
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            menu.close()
                            if (!entry.current) {
                                choice.asked = entry.modelData.value
                                choice.picked(entry.modelData.value)
                            }
                        }
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                Layout.margins: 8
                visible: list.count === 0
                text: qsTr("Nothing matches")
                color: Ui.muted
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
