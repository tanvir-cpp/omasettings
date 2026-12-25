import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// One value picked from a list. Long lists get a field to search them with.
Rectangle {
    id: choice
    // [{ value, label, detail, again }]; one with again can be picked anew
    // while it is the current one.
    property var options: []
    property var value
    property var asked
    property string placeholder: "—"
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
    function open(byKeyboard) {
        menu.byKeyboard = byKeyboard === true
        menu.open()
    }
    function take(option) {
        menu.close()
        if (option.value === shown && !option.again)
            return
        asked = option.value
        picked(option.value)
    }

    implicitWidth: Math.min(Ui.px(280), Math.max(Ui.px(140), current.implicitWidth + Ui.px(50)))
    implicitHeight: Ui.px(34)
    radius: Ui.round(Ui.px(8))
    color: area.pressed || menu.opened ? Ui.track : area.containsMouse ? Ui.press : Ui.hover
    border.color: Ui.line
    border.width: 1
    opacity: enabled ? 1 : 0.4

    activeFocusOnTab: true
    Keys.onSpacePressed: open(true)
    Keys.onReturnPressed: open(true)
    Accessible.role: Accessible.ComboBox
    Accessible.name: Ui.titleOf(choice)
    Accessible.description: labelFor(shown)
    Accessible.onPressAction: open(true)

    onValueChanged: asked = undefined
    Connections {
        target: backend
        function onSettled() { choice.asked = undefined }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Ui.px(14)
        anchors.rightMargin: Ui.px(10)
        spacing: Ui.px(8)

        Label {
            id: current
            Layout.fillWidth: true
            text: choice.labelFor(choice.shown)
            horizontalAlignment: Text.AlignLeft
            color: Ui.strong
            font.pixelSize: Ui.px(13)
            elide: Text.ElideRight
        }
        Icon { name: "down"; size: Ui.px(14); color: Ui.muted }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: choice.open()
    }
    FocusRing {}

    Popup {
        id: menu
        property bool byKeyboard: false
        y: choice.height + 4
        x: choice.width - width
        width: Math.max(choice.width, Ui.px(280))
        // Kept inside the window when the row is near its edge.
        margins: 8
        padding: 6
        focus: true
        Material.roundedScale: theme.radius
        background: Rectangle {
            color: Ui.panel
            border.color: Ui.line
            radius: Ui.radius
        }
        // The keyboard goes back where it came from, so the window's
        // shortcuts work again.
        onClosed: {
            if (byKeyboard)
                choice.forceActiveFocus()
            else if (Ui.home)
                Ui.home.forceActiveFocus()
        }
        onOpened: {
            filter.text = ""
            list.currentIndex = Math.max(0, choice.options.findIndex(option => option.value === choice.shown))
            list.positionViewAtIndex(list.currentIndex, ListView.Center)
            if (choice.searchable)
                filter.forceActiveFocus()
            else
                list.forceActiveFocus()
        }

        contentItem: ColumnLayout {
            spacing: 6
            LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
            LayoutMirroring.childrenInherit: true

            Field {
                id: filter
                objectName: "choiceFilter"
                Layout.fillWidth: true
                visible: choice.searchable
                placeholder: qsTr("Search")
                font.pixelSize: Ui.px(13)
                onTextChanged: list.currentIndex = 0
                onAccepted: list.takeCurrent()
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onUpPressed: list.decrementCurrentIndex()
            }

            ListView {
                id: list
                function takeCurrent() {
                    if (currentIndex >= 0 && currentIndex < count)
                        choice.take(model[currentIndex])
                }
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, Ui.px(320))
                clip: true
                keyNavigationEnabled: true
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                Keys.onReturnPressed: takeCurrent()
                Keys.onSpacePressed: takeCurrent()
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
                    required property int index
                    objectName: "choiceEntry-" + modelData.value
                    readonly property bool current: choice.shown === modelData.value
                    width: ListView.view.width
                    height: Ui.px(36)
                    radius: Ui.small
                    color: ListView.isCurrentItem ? Ui.press : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Ui.px(10)
                        anchors.rightMargin: Ui.px(10)
                        spacing: Ui.px(10)

                        Label {
                            text: entry.modelData.label
                            horizontalAlignment: Text.AlignLeft
                            color: Ui.strong
                            font.pixelSize: Ui.px(13)
                            font.weight: entry.current ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                            Layout.maximumWidth: entry.width * (entry.modelData.detail ? 0.6 : 0.85)
                        }
                        Label {
                            Layout.fillWidth: true
                            text: entry.modelData.detail || ""
                            horizontalAlignment: Text.AlignLeft
                            color: Ui.muted
                            font.pixelSize: Ui.px(12)
                            elide: Text.ElideRight
                        }
                        Icon {
                            name: "check"
                            size: Ui.px(15)
                            color: theme.accent
                            visible: entry.current
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: list.currentIndex = entry.index
                        onClicked: choice.take(entry.modelData)
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                Layout.margins: Ui.px(8)
                visible: list.count === 0
                text: qsTr("Nothing matches")
                color: Ui.muted
                font.pixelSize: Ui.px(13)
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
