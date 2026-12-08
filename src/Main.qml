import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1060
    height: 740
    minimumWidth: 780
    minimumHeight: 520
    visible: true
    title: qsTr("Settings")
    color: theme.background

    Material.theme: theme.light ? Material.Light : Material.Dark
    Material.accent: theme.accent
    Material.background: theme.background
    Material.foreground: theme.foreground

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft

    // Every page: the backend section it shows, its place in the sidebar, and
    // the words that find it from the search field.
    readonly property var sections: [
        { id: "network", page: "NetworkPage.qml", icon: "wifi", tint: "blue", title: qsTr("Wi-Fi & Network"),
          words: qsTr("internet wireless ethernet dns") },
        { id: "bluetooth", page: "BluetoothPage.qml", icon: "bluetooth", tint: "blue", title: qsTr("Bluetooth"),
          words: qsTr("devices headphones pair") },
        { id: "display", page: "DisplayPage.qml", icon: "display", tint: "cyan", title: qsTr("Displays"),
          words: qsTr("monitor brightness resolution scale night light text size") },
        { id: "sound", page: "SoundPage.qml", icon: "sound", tint: "red", title: qsTr("Sound"),
          words: qsTr("volume speakers microphone output input") },
        { id: "appearance", page: "AppearancePage.qml", icon: "appearance", tint: "magenta", title: qsTr("Appearance"),
          words: qsTr("theme font icons background wallpaper corners") },
        { id: "desktop", page: "DesktopPage.qml", icon: "desktop", tint: "orange", title: qsTr("Desktop & Dock"),
          words: qsTr("bar dock windows layout tiling") },
        { id: "power", page: "PowerPage.qml", icon: "power", tint: "green", title: qsTr("Power & Battery"),
          words: qsTr("battery profile performance sleep screensaver") },
        { id: "input", page: "InputPage.qml", icon: "input", tint: "yellow", title: qsTr("Keyboard & Touchpad"),
          words: qsTr("keyboard layout touchpad function keys") },
        { id: "apps", page: "AppsPage.qml", icon: "apps", tint: "cyan", title: qsTr("Default Apps"),
          words: qsTr("browser terminal editor") },
        { id: "region", page: "RegionPage.qml", icon: "region", tint: "green", title: qsTr("Language & Region"),
          words: qsTr("language formats date time zone") },
        { id: "about", page: "AboutPage.qml", icon: "about", tint: "magenta", title: qsTr("About"),
          words: qsTr("version update computer name storage memory") }
    ]
    readonly property var shownSections: {
        const wanted = search.text.trim().toLowerCase()
        if (wanted === "")
            return sections
        return sections.filter(section => (section.title + " " + section.words).toLowerCase().indexOf(wanted) >= 0)
    }
    property string current: "network"
    readonly property var currentSection: sections.find(section => section.id === current) || sections[0]

    function show(id) {
        current = id
        backend.refresh(id)
    }
    function step(by) {
        const list = shownSections
        if (list.length === 0)
            return
        const at = list.findIndex(section => section.id === current)
        show(list[Math.max(0, Math.min(list.length - 1, at < 0 ? 0 : at + by))].id)
    }

    Component.onCompleted: backend.refresh(current)
    // Anything changed elsewhere while the window was in the background, or
    // finished in a terminal this app opened, is read when it comes back.
    onActiveChanged: if (active) backend.refresh(current)

    // Single keys are off while a field has the keyboard, or typing would
    // switch pages.
    readonly property bool typing: activeFocusItem !== null && activeFocusItem.hasOwnProperty("cursorPosition")
    Shortcut { sequence: "?"; enabled: !win.typing; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "F1"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Q"; enabled: !win.typing; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }
    Shortcut { sequence: "R"; enabled: !win.typing; onActivated: backend.refresh(win.current) }
    Shortcut { sequence: "/"; enabled: !win.typing; onActivated: search.forceActiveFocus() }
    Shortcut { sequence: "Ctrl+F"; onActivated: search.forceActiveFocus() }
    Shortcut { sequence: "Down"; enabled: !win.typing; onActivated: win.step(1) }
    Shortcut { sequence: "Up"; enabled: !win.typing; onActivated: win.step(-1) }
    Shortcut { sequence: "J"; enabled: !win.typing; onActivated: win.step(1) }
    Shortcut { sequence: "K"; enabled: !win.typing; onActivated: win.step(-1) }
    Shortcut {
        sequence: "Escape"
        enabled: search.activeFocus || search.text !== ""
        onActivated: { search.text = ""; sidebar.forceActiveFocus() }
    }

    // Right-to-left languages mirror the window; the Translator sets the
    // application's layout direction.
    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                id: sidebar
                Layout.preferredWidth: 272
                Layout.fillHeight: true
                color: Ui.sidebar

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    // The search field, drawn to match the cards.
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        implicitHeight: 36
                        radius: Ui.round(9)
                        color: Ui.hover
                        border.width: 1
                        border.color: search.activeFocus ? theme.accent : Ui.line

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 11
                            anchors.rightMargin: 11
                            spacing: 8

                            Icon { name: "search"; size: 15; color: Ui.muted }
                            TextInput {
                                id: search
                                objectName: "search"
                                Layout.fillWidth: true
                                color: Ui.strong
                                selectionColor: theme.accent
                                selectedTextColor: theme.accentForeground
                                font.pixelSize: 13
                                clip: true
                                onTextChanged: if (win.shownSections.length > 0
                                                   && !win.shownSections.some(section => section.id === win.current))
                                    win.show(win.shownSections[0].id)
                                Keys.onDownPressed: win.step(1)
                                Keys.onUpPressed: win.step(-1)
                                onAccepted: sidebar.forceActiveFocus()

                                Label {
                                    anchors.fill: parent
                                    visible: search.text === ""
                                    text: qsTr("Search")
                                    color: Ui.faint
                                    font.pixelSize: 13
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }
                    }

                    ListView {
                        id: menu
                        objectName: "menu"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        model: win.shownSections
                        delegate: Rectangle {
                            id: entry
                            required property var modelData
                            readonly property bool selected: modelData.id === win.current
                            readonly property color tint: Ui.tint(modelData.tint)
                            width: ListView.view.width
                            height: 42
                            radius: Ui.round(9)
                            color: selected ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.18)
                                            : hover.containsMouse ? Ui.hover : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 10
                                spacing: 11

                                Rectangle {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    radius: Ui.round(7)
                                    color: entry.tint

                                    Icon {
                                        anchors.centerIn: parent
                                        name: entry.modelData.icon
                                        size: 17
                                        weight: 2
                                        color: theme.background
                                    }
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: entry.modelData.title
                                    horizontalAlignment: Text.AlignLeft
                                    color: Ui.strong
                                    font.pixelSize: 14
                                    font.weight: entry.selected ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                }
                            }
                            MouseArea {
                                id: hover
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: win.show(entry.modelData.id)
                            }
                        }

                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 24
                            visible: menu.count === 0
                            text: qsTr("No settings found")
                            color: Ui.muted
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        text: qsTr("Press ? for shortcuts")
                        horizontalAlignment: Text.AlignLeft
                        color: Ui.faint
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 1
                    color: Ui.line
                }
            }

            Loader {
                id: pageLoader
                objectName: "page"
                Layout.fillWidth: true
                Layout.fillHeight: true
                source: win.currentSection.page
            }
        }

        // What went wrong, said in the window, until it is read or replaced.
        Rectangle {
            id: toast
            objectName: "toast"
            anchors.bottom: parent.bottom
            anchors.bottomMargin: backend.error !== "" ? 24 : -height
            x: sidebar.width + (parent.width - sidebar.width - width) / 2
            width: Math.min(parent.width - sidebar.width - 64, toastText.implicitWidth + 76)
            height: Math.max(44, toastText.implicitHeight + 22)
            radius: Ui.radius
            color: Ui.panel
            border.color: Ui.danger
            border.width: 1
            Behavior on anchors.bottomMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 12
                spacing: 12

                Label {
                    id: toastText
                    objectName: "toastText"
                    Layout.fillWidth: true
                    text: backend.error
                    color: Ui.strong
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
                Label {
                    text: "✕"
                    color: Ui.muted
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -10
                        onClicked: backend.clearError()
                    }
                }
            }
        }
    }

    Popup {
        id: help
        objectName: "help"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 28
        background: Rectangle {
            color: Ui.panel
            border.color: Ui.line
            radius: theme.radius
        }

        ColumnLayout {
            spacing: 10
            // A popup is not an Item and doesn't inherit the window's
            // mirroring, so its content opts in.
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Label {
                text: qsTr("Shortcuts")
                color: Ui.strong
                font.pixelSize: 18
                font.weight: Font.DemiBold
                Layout.bottomMargin: 6
            }
            Repeater {
                model: [
                    { keys: "↑ ↓", action: qsTr("Move between pages") },
                    { keys: "/", action: qsTr("Search the settings") },
                    { keys: "R", action: qsTr("Read this page again") },
                    { keys: "Esc", action: qsTr("Clear the search") },
                    { keys: "?", action: qsTr("Show or hide the shortcuts") },
                    { keys: "Q", action: qsTr("Quit") }
                ]
                delegate: RowLayout {
                    required property var modelData
                    spacing: 24

                    Label {
                        Layout.preferredWidth: 64
                        text: modelData.keys
                        color: theme.accent
                        font.bold: true
                    }
                    Label { text: modelData.action; color: Ui.fg }
                }
            }
        }
    }
}
