import Quickshell
import QtQuick
import QtQuick.Layouts

// Control Center: its four layouts, then the panel's own blocks (ControlCenterGrid.qml), always being edited here. Beside
// them the picked block's sizes and everything that can be added. Saved in Config.controlCenter; what a change does is
// ControlCenter.qml's, the same as for the panel's own editing.
ColumnLayout {
    id: page
    spacing: 20

    readonly property PanelState preview: PanelState { editing: true }
    readonly property bool wide: width >= 640 && ControlCenter.columns === 4   // the options beside the blocks, else under them

    // ---- what can be added: the built-in blocks by kind, or what the words typed find ----
    property string query
    readonly property var found: {
        const words = query.trim().toLowerCase().split(/\s+/).filter(w => w)
        if (!words.length) return []
        const hit = text => words.every(w => text.toLowerCase().includes(w))
        const same = Object.values(ControlCenter.actionIds).concat(Object.keys(ControlCenter.items))   // these have a block of their own
        const blocks = ControlCenter.unused.filter(id => { const i = ControlCenter.info(id); return hit(i.label + " " + (i.hint ?? "") + " " + i.group) })
        const actions = Actions.all.filter(a => !same.includes(a.id) && Actions.available(a) && hit(a.name + " " + (a.words ?? ""))).map(a => "action:" + a.id)
        const apps = DesktopEntries.applications.values.filter(e => !e.noDisplay && hit(e.name + " " + e.id)).map(e => "app:" + e.id)
        const pages = SettingsApp.shownPages.filter(p => hit(p.name + " settings " + p.keys)).map(p => "settings:" + p.id)
        return [["Blocks", blocks], ["Apps", apps], ["Actions", actions], ["Settings pages", pages]]
            .map(g => ({ name: g[0], ids: g[1].filter(id => !ControlCenter.has(id)).slice(0, 8) })).filter(g => g.ids.length)
    }
    readonly property var groups: query.trim() ? found
        : ["Connections", "Sound", "Screen", "Tools", "System"].map(g => ({ name: g, ids: ControlCenter.unused.filter(id => ControlCenter.info(id).group === g) })).filter(g => g.ids.length)

    // the page's scroll view, so the blocks can stay in sight while you work down what can be added
    property Item flick: null
    function findFlick() { let p = parent; while (p && p.contentY === undefined) p = p.parent; flick = p }
    Component.onCompleted: Qt.callLater(findFlick)   // once the Loader has put the page in it
    onParentChanged: findFlick()

    GridLayout {
        Layout.fillWidth: true
        columns: page.width >= 640 ? 4 : 2
        columnSpacing: Theme.spaceS
        rowSpacing: Theme.spaceS
        uniformCellWidths: true
        Repeater {
            model: Object.keys(ControlCenter.layouts)
            ControlCenterLayoutCard { required property string modelData; layoutId: modelData; Layout.fillWidth: true; Layout.fillHeight: true }
        }
    }

    Item {
        id: desk
        Layout.fillWidth: true
        implicitHeight: page.wide ? Math.max(side.implicitHeight, stage.height) : stage.height + 20 + side.implicitHeight

        Rectangle {   // the island's own ground, so the blocks look as they do on it
            id: stage
            readonly property int margin: Theme.spaceL
            readonly property real s: Math.min(1, (width - margin * 2) / grid.implicitWidth)
            readonly property real scrolled: page.flick ? (page.flick.contentY, desk.y, page.y, -desk.mapToItem(page.flick, 0, 0).y + 16) : 0
            y: page.wide ? Math.max(0, Math.min(scrolled, desk.height - height)) : 0
            width: page.wide ? Math.min(grid.implicitWidth + margin * 2, page.width - 270 - 20) : parent.width
            height: note.implicitHeight + grid.implicitHeight * s + margin * 3
            radius: Theme.radiusPanel
            color: Theme.islandGround
            border { width: 1; color: Theme.stroke }
            MouseArea { anchors.fill: parent; onClicked: page.preview.picked = ""; Accessible.ignored: true }
            Text {
                id: note
                x: stage.margin; y: stage.margin
                width: parent.width - stage.margin * 2
                text: "Drag a block to move it, its corner to resize it. By keyboard: arrows, plus and minus, Delete."
                wrapMode: Text.Wrap
                color: Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }
            ControlCenterGrid {
                id: grid
                x: (parent.width - width * stage.s) / 2; y: note.y + note.height + stage.margin
                width: implicitWidth; height: implicitHeight
                scale: stage.s
                transformOrigin: Item.TopLeft
                host: page.preview
            }
        }

        ColumnLayout {
            id: side
            x: page.wide ? stage.width + 20 : 0
            y: page.wide ? 0 : stage.height + 20
            width: parent.width - x
            spacing: 20

            SettingGroup {
                visible: picked.blockId !== ""
                title: "Picked block"
                ControlCenterPicked { id: picked; Layout.fillWidth: true; Layout.margins: 12; host: page.preview; about: true }
            }

            SettingGroup {
                title: "Add a block"
                TextField {
                    Layout.fillWidth: true
                    Layout.margins: 12
                    Layout.bottomMargin: 4
                    placeholder: "Find apps, actions and pages"
                    accessibleName: "Find a block, app, action or Settings page to add"
                    text: page.query
                    onTextChanged: page.query = text
                }
                Repeater {
                    model: page.groups
                    ColumnLayout {
                        id: group
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: 12; Layout.rightMargin: 12; Layout.topMargin: 8
                        spacing: 6
                        Text { text: group.modelData.name; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold } }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: group.modelData.ids
                                ControlCenterChip { required property string modelData; blockId: modelData; onAdded: page.preview.picked = blockId }
                            }
                        }
                    }
                }
                Text {
                    visible: page.groups.length === 0
                    Layout.margins: 12
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: page.query.trim() ? "Nothing matches, or it is on the panel already" : "Every built-in block is on the panel. Type to find apps and actions."
                    color: Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
                Item { implicitHeight: 12 }
            }

            SettingGroup {
                title: "Look"
                SettingRow {
                    label: "Spacing"
                    ConfigChoice { section: "controlCenter"; key: "style"; values: ["panel", "compact"]; labels: ["Regular", "Compact"] }
                }
                SettingRow {
                    label: "Width"
                    hint: ControlCenter.layout === "shelf" ? "Of four cells; Shelf has eight where they fit. The bar items' panels take it too" : "The bar items' panels take it too"
                    ConfigSlider { section: "controlCenter"; key: "width"; from: 280; to: 460; step: 10; format: v => v + " px" }
                }
                SettingRow {
                    label: "Processor temperature"
                    hint: "Beside the battery at the top"
                    ConfigToggle { section: "controlCenter"; key: "showHardware" }
                }
            }
        }
    }

    ResetGroup { sections: ["controlCenter"] }
}
