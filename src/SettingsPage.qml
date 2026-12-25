import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// One page of settings: a title, then groups, scrolling when they don't fit.
Flickable {
    id: page
    property string title
    // The backend's section the page shows, to say when it is being read.
    property string section
    readonly property var values: backend[section]
    default property alias content: groups.data

    // Shown once it has been read, so nothing is seen at a value it doesn't
    // have; but never held back long by one slow answer.
    readonly property bool ready: values.loaded === true || waited
    property bool waited: false
    Timer { running: !page.ready; interval: 1200; onTriggered: page.waited = true }

    contentWidth: width
    contentHeight: column.implicitHeight + Ui.px(68)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
    Behavior on contentY { enabled: page.revealing; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    // Brings what the keyboard is on, or the setting searched for, into view.
    property bool revealing: false
    function reveal(item) {
        const top = item.mapToItem(contentItem, 0, 0).y - Ui.px(48)
        const bottom = top + item.height + Ui.px(96)
        const most = Math.max(0, contentHeight - height)
        revealing = true
        if (top < contentY)
            contentY = Math.max(0, top)
        else if (bottom > contentY + height)
            contentY = Math.min(most, bottom - height)
        revealing = false
    }
    function within(item) {
        for (let at = item; at; at = at.parent) {
            if (at === column)
                return true
        }
        return false
    }
    function firstFound(from) {
        for (let i = 0; i < from.children.length; ++i) {
            const child = from.children[i]
            if (child.found === true)
                return child
            const deeper = firstFound(child)
            if (deeper)
                return deeper
        }
        return null
    }
    readonly property Item focused: Window.activeFocusItem
    onFocusedChanged: if (focused && within(focused)) reveal(focused)
    function showFound() {
        const row = Ui.query === "" ? null : firstFound(column)
        if (row)
            reveal(row)
    }
    // Once the rows have been laid out. A timer goes with the page, where a
    // delayed call would still run after the page has been left.
    Timer { id: finding; interval: 0; onTriggered: page.showFound() }
    onReadyChanged: finding.restart()
    Connections {
        target: Ui
        function onQueryChanged() { finding.restart() }
    }

    ColumnLayout {
        id: column
        y: Ui.px(30)
        // Wide windows keep the rows a readable length instead of stretching them.
        width: Math.min(page.width - 2 * Math.min(Ui.px(36), page.width * 0.05), Ui.px(760))
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Ui.px(22)

        RowLayout {
            Layout.fillWidth: true
            spacing: Ui.px(12)

            Label {
                Layout.fillWidth: true
                text: page.title
                horizontalAlignment: Text.AlignLeft
                color: Ui.strong
                font.pixelSize: Ui.px(26)
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Accessible.role: Accessible.Heading
            }
            PillButton {
                objectName: "readAgain"
                text: qsTr("Read this page again")
                icon: "refresh"
                busy: page.values.reading === true
                onClicked: backend.refresh(page.section)
            }
        }

        ColumnLayout {
            id: groups
            Layout.fillWidth: true
            spacing: Ui.px(22)
            enabled: page.ready
            opacity: page.ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
    }
}
