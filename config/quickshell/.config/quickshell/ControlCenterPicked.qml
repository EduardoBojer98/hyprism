import QtQuick
import QtQuick.Layouts

// Editing the Control Center: the picked block's name, the sizes it comes in here, and the way off the panel.
ColumnLayout {
    id: sel
    property var host: null       // whose `picked` it is about (PanelState)
    property bool about: false    // with a line on what the block does
    readonly property string blockId: host && ControlCenter.has(host.picked) ? host.picked : ""
    readonly property var it: blockId ? ControlCenter.info(blockId) : ({ label: "", glyph: "" })
    readonly property var sizes: blockId ? ControlCenter.sizesOf(blockId) : []
    visible: blockId !== ""
    spacing: Theme.spaceS

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceS
        Text { text: sel.it.glyph; color: Theme.accent; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
        Text { Layout.fillWidth: true; text: Tr.t(sel.it.label); elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold } }
        PillButton { text: "Remove"; onClicked: ControlCenter.remove(sel.blockId) }
    }
    Text {
        visible: sel.about && text !== ""
        Layout.fillWidth: true
        text: sel.it.hint ?? ""
        wrapMode: Text.Wrap
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }
    ControlCenterSegmented {
        visible: sel.sizes.length > 1
        options: sel.sizes.map(s => ControlCenter.sizeName(s))
        current: sel.sizes.indexOf(ControlCenter.sizeOf(sel.blockId))
        accessibleName: "Size of " + sel.it.label
        onPicked: i => ControlCenter.resize(sel.blockId, sel.sizes[i])
    }
}
