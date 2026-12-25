import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Pictures to pick from: the first two rows, and the rest when asked for.
ColumnLayout {
    id: grid
    property string title
    property var model: []
    property string empty
    property Component delegate
    // Tells which one is picked, so it is among those shown.
    property var isCurrent: () => false
    property bool all: false
    readonly property int fits: Math.max(2, Math.floor(width / Ui.px(200))) * 2
    readonly property var shown: {
        if (all || model.length <= fits)
            return model
        const first = model.slice(0, fits)
        const at = model.findIndex(isCurrent)
        if (at >= fits)
            first[fits - 1] = model[at]
        return first
    }

    Layout.fillWidth: true
    spacing: Ui.px(8)

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Ui.px(4)

        Heading { Layout.fillWidth: true; text: grid.title }
        PillButton {
            visible: grid.model.length > grid.fits
            text: grid.all ? qsTr("Show fewer") : qsTr("Show all %1").arg(grid.model.length)
            onClicked: grid.all = !grid.all
        }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: grid.fits / 2
        columnSpacing: Ui.px(12)
        rowSpacing: Ui.px(12)
        uniformCellWidths: true

        Repeater { model: grid.shown; delegate: grid.delegate }
    }
    Label {
        Layout.leftMargin: Ui.px(4)
        visible: grid.model.length === 0
        text: grid.empty
        color: Ui.muted
        font.pixelSize: Ui.px(13)
    }
}
