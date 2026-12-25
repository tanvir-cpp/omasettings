import QtQuick
import QtQuick.Controls

// What the card or grid under it is about.
Label {
    horizontalAlignment: Text.AlignLeft
    color: Ui.muted
    font.pixelSize: Ui.px(13)
    font.weight: Font.DemiBold
    elide: Text.ElideRight
    Accessible.role: Accessible.Heading
}
