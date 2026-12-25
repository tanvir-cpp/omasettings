import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1060
    height: 740
    // A window tiled beside another gets half a screen or less. Larger text
    // needs more of it for the same controls.
    minimumWidth: Ui.px(420)
    minimumHeight: 400
    visible: true
    title: qsTr("Settings")
    color: theme.background

    Material.theme: theme.light ? Material.Light : Material.Dark
    Material.accent: theme.accent
    Material.background: theme.background
    Material.foreground: theme.foreground

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft

    // Every page: the backend section it shows, the group it stands with in
    // the sidebar, the settings on it, and other words that find it from the
    // search field.
    readonly property var sections: [
        { id: "network", group: 0, page: "NetworkPage.qml", icon: "wifi", title: qsTr("Wi-Fi & Network"),
          settings: [qsTr("Wi-Fi"), qsTr("Wi-Fi band"), qsTr("IP address"), qsTr("Share this network"), qsTr("DNS provider")],
          words: qsTr("internet wireless ethernet dns") },
        { id: "bluetooth", group: 0, page: "BluetoothPage.qml", icon: "bluetooth", title: qsTr("Bluetooth"),
          settings: [qsTr("Bluetooth")],
          words: qsTr("devices headphones pair") },
        { id: "display", group: 1, page: "DisplayPage.qml", icon: "display", title: qsTr("Displays"),
          settings: [qsTr("Brightness"), qsTr("Night light"), qsTr("Text size"), qsTr("Resolution"), qsTr("Scale"), qsTr("Rotation")],
          words: qsTr("monitor brightness resolution scale night light text size") },
        { id: "sound", group: 1, page: "SoundPage.qml", icon: "sound", title: qsTr("Sound"),
          settings: [qsTr("Volume"), qsTr("Input level"), qsTr("Speaker tuning")],
          words: qsTr("volume speakers microphone output input") },
        { id: "input", group: 1, page: "InputPage.qml", icon: "input", title: qsTr("Keyboard & Touchpad"),
          settings: [qsTr("Layouts"), qsTr("Input methods"), qsTr("Backlight"), qsTr("Top row"), qsTr("Touchpad"), qsTr("Touchscreen")],
          words: qsTr("keyboard layout touchpad function keys") },
        { id: "power", group: 1, page: "PowerPage.qml", icon: "power", title: qsTr("Power & Battery"),
          settings: [qsTr("Mode"), qsTr("Charging"), qsTr("Stay awake"), qsTr("Screensaver")],
          words: qsTr("battery profile performance sleep screensaver") },
        { id: "appearance", group: 2, page: "AppearancePage.qml", icon: "appearance", title: qsTr("Appearance"),
          settings: [qsTr("Font"), qsTr("App icons"), qsTr("Background intros"), qsTr("Corners"), qsTr("Transparency"),
                     qsTr("Gaps"), qsTr("Animations")],
          words: qsTr("theme font icons background wallpaper corners") },
        { id: "desktop", group: 2, page: "DesktopPage.qml", icon: "desktop", title: qsTr("Desktop & Dock"),
          settings: [qsTr("Show the dock"), qsTr("New workspaces"), qsTr("Square lone windows"), qsTr("Do not disturb")],
          words: qsTr("bar dock windows layout tiling notifications") },
        { id: "apps", group: 2, page: "AppsPage.qml", icon: "apps", title: qsTr("Default Apps"),
          settings: [qsTr("Web browser"), qsTr("Terminal"), qsTr("Text editor"), qsTr("Coding agent"), qsTr("Dictation")],
          words: qsTr("browser terminal editor") },
        { id: "region", group: 3, page: "RegionPage.qml", icon: "region", title: qsTr("Language & Region"),
          settings: [qsTr("Language"), qsTr("Formats"), qsTr("Chinese, Japanese and Korean text"), qsTr("Time zone")],
          words: qsTr("language formats date time zone") },
        { id: "security", group: 3, page: "SecurityPage.qml", icon: "security", title: qsTr("Security"),
          settings: [qsTr("Password"), qsTr("Fingerprint"), qsTr("Security key"), qsTr("Remote login"), qsTr("SSH agent")],
          words: qsTr("password fingerprint key ssh login") },
        { id: "about", group: 3, page: "AboutPage.qml", icon: "about", title: qsTr("About"),
          settings: [qsTr("Updates"), qsTr("Release channel"), qsTr("Firmware"), qsTr("Kernel"), qsTr("Processor"),
                     qsTr("Memory"), qsTr("Storage")],
          words: qsTr("version update computer name storage memory") }
    ]
    // The pages the search leaves, each with the settings on it that match.
    readonly property var shownSections: {
        const wanted = search.text.trim().toLowerCase()
        if (wanted === "")
            return sections
        return sections.filter(section => (section.title + " " + section.settings.join(" ") + " " + section.words)
                                          .toLowerCase().indexOf(wanted) >= 0)
    }
    function hits(section) {
        return section.settings.filter(setting => setting !== section.title && Ui.matches(setting)).join(" · ")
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

    Component.onCompleted: {
        Ui.home = sidebar
        backend.refresh(current)
    }
    // Anything changed elsewhere while the window was in the background, or
    // finished in a terminal this app opened, is read when it comes back.
    onActiveChanged: if (active) backend.refresh(current)

    // Single keys are off while a field has the keyboard, or typing would
    // switch pages, and while a list or a question is open over the page.
    readonly property bool typing: activeFocusItem !== null && activeFocusItem.hasOwnProperty("cursorPosition")
    readonly property bool free: !typing && !root.covered
    Shortcut { sequence: "?"; enabled: win.free || help.opened; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "F1"; enabled: !root.covered || help.opened; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Q"; enabled: win.free; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }
    Shortcut { sequence: "R"; enabled: win.free; onActivated: { backend.refresh(win.current); if (win.current === "about") backend.refresh("updates") } }
    Shortcut { sequence: "/"; enabled: win.free; onActivated: search.forceActiveFocus() }
    Shortcut { sequence: "Ctrl+F"; enabled: !root.covered; onActivated: search.forceActiveFocus() }
    Shortcut { sequence: "Down"; enabled: win.free; onActivated: win.step(1) }
    Shortcut { sequence: "Up"; enabled: win.free; onActivated: win.step(-1) }
    Shortcut { sequence: "J"; enabled: win.free; onActivated: win.step(1) }
    Shortcut { sequence: "K"; enabled: win.free; onActivated: win.step(-1) }
    Shortcut {
        sequence: "Escape"
        enabled: !root.covered
        onActivated: { search.text = ""; sidebar.forceActiveFocus() }
    }

    // Right-to-left languages mirror the window; the Translator sets the
    // application's layout direction.
    Item {
        id: root
        readonly property bool covered: Overlay.overlay !== null && Overlay.overlay.visible
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                id: sidebar
                objectName: "sidebar"
                // Down to icons in a narrow window, and back while searching.
                readonly property bool compact: win.width < Ui.px(720) && !search.activeFocus && search.text === ""
                Layout.preferredWidth: compact ? Ui.px(60) : Math.min(Ui.px(248), win.width * 0.45)
                Layout.fillHeight: true
                color: Ui.sidebar
                Behavior on Layout.preferredWidth { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Ui.px(12)
                    spacing: Ui.px(12)

                    // The search field, drawn to match the cards.
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: Ui.px(6)
                        implicitHeight: Ui.px(36)
                        radius: Ui.round(Ui.px(9))
                        color: Ui.hover
                        border.width: 1
                        border.color: search.activeFocus ? theme.accent : Ui.line
                        clip: true

                        Icon {
                            id: glass
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: Ui.px(10)
                            name: "search"
                            size: Ui.px(16)
                            color: Ui.muted
                        }
                        TextInput {
                            id: search
                            objectName: "search"
                            anchors.left: glass.right
                            anchors.right: clear.visible ? clear.left : parent.right
                            anchors.leftMargin: Ui.px(8)
                            anchors.rightMargin: Ui.px(8)
                            anchors.verticalCenter: parent.verticalCenter
                            opacity: sidebar.compact ? 0 : 1
                            horizontalAlignment: TextInput.AlignLeft
                            color: Ui.strong
                            selectionColor: theme.accent
                            selectedTextColor: theme.accentForeground
                            font.pixelSize: Ui.px(13)
                            clip: true
                            Accessible.name: qsTr("Search the settings")
                            onTextChanged: {
                                Ui.query = text.trim().toLowerCase()
                                if (win.shownSections.length > 0
                                        && !win.shownSections.some(section => section.id === win.current))
                                    win.show(win.shownSections[0].id)
                            }
                            Keys.onDownPressed: win.step(1)
                            Keys.onUpPressed: win.step(-1)
                            onAccepted: sidebar.forceActiveFocus()
                        }
                        Label {
                            anchors.fill: search
                            visible: search.text === "" && !sidebar.compact
                            text: qsTr("Search")
                            horizontalAlignment: Text.AlignLeft
                            verticalAlignment: Text.AlignVCenter
                            color: Ui.muted
                            font.pixelSize: Ui.px(13)
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: !search.activeFocus
                            cursorShape: Qt.IBeamCursor
                            onClicked: search.forceActiveFocus()
                        }
                        Label {
                            id: clear
                            objectName: "clearSearch"
                            anchors.right: parent.right
                            anchors.rightMargin: Ui.px(10)
                            anchors.verticalCenter: parent.verticalCenter
                            visible: search.text !== ""
                            text: "✕"
                            color: Ui.muted
                            font.pixelSize: Ui.px(12)
                            Accessible.role: Accessible.Button
                            Accessible.name: qsTr("Clear the search")
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -8
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { search.text = ""; sidebar.forceActiveFocus() }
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
                        currentIndex: win.shownSections.findIndex(section => section.id === win.current)
                        highlightMoveDuration: 0
                        delegate: Item {
                            id: entry
                            required property var modelData
                            required property int index
                            readonly property bool selected: modelData.id === win.current
                            readonly property string hits: win.hits(modelData)
                            // A gap where one group of pages ends and the next begins.
                            readonly property int gap: index > 0 && win.shownSections[index - 1]
                                                       && win.shownSections[index - 1].group !== modelData.group ? Ui.px(14) : 0
                            width: ListView.view.width
                            height: gap + Ui.px(hits !== "" ? 50 : 36)
                            Accessible.role: Accessible.ListItem
                            Accessible.name: modelData.title
                            Accessible.selected: selected

                            Rectangle {
                                anchors.fill: parent
                                anchors.topMargin: entry.gap
                                radius: Ui.round(Ui.px(8))
                                color: entry.selected ? Ui.tinted : hover.containsMouse ? Ui.hover : "transparent"

                                Icon {
                                    id: badge
                                    anchors.left: parent.left
                                    anchors.leftMargin: Ui.px(9)
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: entry.modelData.icon
                                    color: entry.selected ? theme.accent : Ui.muted
                                }
                                ColumnLayout {
                                    anchors.left: badge.right
                                    anchors.right: parent.right
                                    anchors.leftMargin: Ui.px(12)
                                    anchors.rightMargin: Ui.px(8)
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: !sidebar.compact
                                    spacing: 1

                                    Label {
                                        Layout.fillWidth: true
                                        text: entry.modelData.title
                                        horizontalAlignment: Text.AlignLeft
                                        color: entry.selected ? Ui.strong : Ui.fg
                                        font.pixelSize: Ui.px(14)
                                        font.weight: entry.selected ? Font.DemiBold : Font.Normal
                                        elide: Text.ElideRight
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: entry.hits
                                        horizontalAlignment: Text.AlignLeft
                                        color: Ui.muted
                                        font.pixelSize: Ui.px(11)
                                        elide: Text.ElideRight
                                    }
                                }
                                MouseArea {
                                    id: hover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.show(entry.modelData.id)
                                }
                            }
                        }

                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: Ui.px(24)
                            visible: menu.count === 0
                            text: qsTr("No settings found")
                            color: Ui.muted
                            font.pixelSize: Ui.px(13)
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        Layout.leftMargin: Ui.px(6)
                        visible: !sidebar.compact
                        text: qsTr("Press ? for shortcuts")
                        horizontalAlignment: Text.AlignLeft
                        color: Ui.faint
                        font.pixelSize: Ui.px(12)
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
            anchors.bottomMargin: backend.error !== "" ? Ui.px(24) : -height
            x: win.rightToLeft ? (parent.width - sidebar.width - width) / 2
                               : sidebar.width + (parent.width - sidebar.width - width) / 2
            width: Math.min(parent.width - sidebar.width - 32, toastText.implicitWidth + Ui.px(76))
            height: Math.max(Ui.px(44), toastText.implicitHeight + Ui.px(22))
            radius: Ui.radius
            color: Ui.panel
            border.color: Ui.danger
            border.width: 1
            Behavior on anchors.bottomMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Ui.px(16)
                anchors.rightMargin: Ui.px(12)
                spacing: Ui.px(12)

                Label {
                    id: toastText
                    objectName: "toastText"
                    Layout.fillWidth: true
                    text: backend.error
                    horizontalAlignment: Text.AlignLeft
                    color: Ui.strong
                    font.pixelSize: Ui.px(13)
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    Accessible.role: Accessible.AlertMessage
                }
                Label {
                    text: "✕"
                    color: Ui.muted
                    font.pixelSize: Ui.px(13)
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Dismiss")
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -10
                        cursorShape: Qt.PointingHandCursor
                        onClicked: backend.clearError()
                    }
                }
            }
        }
    }

    Popup {
        id: help
        objectName: "help"
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        focus: true
        padding: Ui.px(28)
        // Material dims a dark window with white, which washes it out.
        Overlay.modal: Rectangle {
            color: Qt.rgba(0, 0, 0, 0.5)
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }
        background: Rectangle {
            color: Ui.panel
            border.color: Ui.line
            radius: theme.radius
        }

        ColumnLayout {
            spacing: Ui.px(10)
            // A popup is not an Item and doesn't inherit the window's
            // mirroring, so its content opts in.
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Label {
                text: qsTr("Shortcuts")
                color: Ui.strong
                font.pixelSize: Ui.px(18)
                font.weight: Font.DemiBold
                Layout.bottomMargin: Ui.px(6)
            }
            Repeater {
                model: [
                    { keys: "↑ ↓", action: qsTr("Move between pages") },
                    { keys: "Tab", action: qsTr("Move between the settings on a page") },
                    { keys: "← →", action: qsTr("Pick another choice, or move a slider") },
                    { keys: "Space", action: qsTr("Press or switch what is selected") },
                    { keys: "/", action: qsTr("Search the settings") },
                    { keys: "R", action: qsTr("Read this page again") },
                    { keys: "Esc", action: qsTr("Clear the search") },
                    { keys: "?", action: qsTr("Show or hide the shortcuts") },
                    { keys: "Q", action: qsTr("Quit") }
                ]
                delegate: RowLayout {
                    required property var modelData
                    spacing: Ui.px(24)

                    Label {
                        Layout.preferredWidth: Ui.px(64)
                        text: modelData.keys
                        color: theme.accent
                        font.pixelSize: Ui.px(13)
                        font.bold: true
                    }
                    Label { text: modelData.action; color: Ui.fg; font.pixelSize: Ui.px(13) }
                }
            }
        }
    }
}
