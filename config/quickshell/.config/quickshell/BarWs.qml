import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick

// Workspaces of one monitor, across a horizontal bar or down a vertical one: a recessed pill with a cell per
// workspace. A cell shows its number and the apps open on it (small icons); the current one is an accent pill
// that springs from cell to cell, like the island. Settings (the item's `cfg`): `numbers`, `icons`, `empty`.
// Empty workspaces are faint, one needing attention is amber. Hover lists the windows, click goes there,
// scroll steps through them. A + at the end (Settings > Workspaces > New workspace button, dynamic workspaces
// only) opens the lowest free workspace on this screen and goes there.
Item {
    id: ws
    required property var monitor
    property var cfg: ({})
    property bool vertical: false
    property int thickness: Theme.barSize               // the bar's height (or width when vertical)
    property color tone: Theme.text                     // ink on this bar's ground
    property color dim: Theme.subtext
    readonly property bool showNumbers: cfg.numbers !== false
    readonly property bool showIcons: cfg.icons !== false
    readonly property bool showEmpty: cfg.empty !== false
    readonly property int track: Math.min(thickness - Theme.spaceS, Theme.iconMedium + Theme.spaceS)   // the pill's thickness
    readonly property int maxIcons: 3
    property int built: 0
    readonly property var all: Sys.workspacesOf(monitor)
    readonly property var list: all.filter(w => showEmpty || w.active || w.toplevels.values.length > 0)
    readonly property int current: list.findIndex(w => w.active)
    readonly property bool adds: Config.workspaces.newButton && Config.workspaces.mode !== "fixed"
    // the pointer is on this bar, so this screen has focus: the next empty workspace after this one opens here
    function addOne() { Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.focus({ workspace = "emptyn" })']) }
    function step(d) { const next = list[current + (d < 0 ? 1 : -1)]; if (next) next.activate() }
    function appOf(t) { return String(t.wayland?.appId ?? t.lastIpcObject?.class ?? "") }
    // the distinct apps on a workspace, in window order
    function apps(w) { return Array.from(new Set(w.toplevels.values.map(t => appOf(t)).filter(a => a !== ""))) }
    function tip(w) {
        const t = w.toplevels.values
        if (t.length === 0) return "Workspace " + w.id + " (empty)"
        const rows = t.slice(0, 6).map(x => "\u2022 " + String(x.title || appOf(x)).slice(0, 48))
        return "Workspace " + w.id + "\n" + rows.join("\n") + (t.length > 6 ? "\n+" + (t.length - 6) + " more" : "")
    }

    implicitWidth: pill.width
    implicitHeight: pill.height

    Rectangle {   // the recessed pill behind the set
        id: pill
        anchors.centerIn: parent
        width: ws.vertical ? ws.track : flow.implicitWidth + Theme.spaceXs
        height: ws.vertical ? flow.implicitHeight + Theme.spaceXs : ws.track
        radius: Math.min(width, height) / 2
        color: Theme.fill
        border { color: Theme.stroke; width: 1 }
    }

    Rectangle {   // the current one: one accent pill that springs between cells
        id: thumb
        readonly property Item at: { ws.built; return cells.itemAt(ws.current) }   // itemAt() doesn't notify: `built` re-asks
        readonly property real damping: Math.min(1, Theme.islandDamping + 0.22)
        visible: at !== null
        x: flow.x + (at?.x ?? 0); y: flow.y + (at?.y ?? 0)
        width: at?.width ?? 0; height: at?.height ?? 0
        radius: Math.min(width, height) / 2
        color: Theme.barAccent
        Behavior on x { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on y { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on width { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on height { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
    }

    Grid {
        id: flow
        anchors.centerIn: parent
        // one row or one column: only `columns` is set (setting rows too adds spacing for empty rows)
        columns: ws.vertical ? 1 : Math.max(1, visibleChildren.filter(c => c.width > 0).length)
        spacing: 0
        verticalItemAlignment: Grid.AlignVCenter
        horizontalItemAlignment: Grid.AlignHCenter

        Repeater {
            id: cells
            model: ws.list
            onItemAdded: ws.built++
            onItemRemoved: ws.built++
            Item {
                id: cell
                required property HyprlandWorkspace modelData
                required property int index
                readonly property bool on: index === ws.current
                readonly property var tops: ws.apps(modelData)
                readonly property bool busy: modelData.toplevels.values.length > 0
                readonly property bool icons: ws.showIcons && tops.length > 0
                // with neither number nor icons a cell is a dot, so it never collapses to nothing
                readonly property bool number: ws.showNumbers || !icons

                implicitWidth: ws.vertical ? ws.track - Theme.spaceXs : Math.max(content.implicitWidth + Theme.spaceM, ws.track - Theme.spaceXs)
                implicitHeight: ws.vertical ? Math.max(content.implicitHeight + Theme.spaceM, ws.track - Theme.spaceXs) : ws.track - Theme.spaceXs
                Behavior on implicitWidth { enabled: Theme.animate && !ws.vertical; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
                Behavior on implicitHeight { enabled: Theme.animate && ws.vertical; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }

                Rectangle {   // hover wash on a cell that isn't current
                    anchors.fill: parent
                    radius: Math.min(width, height) / 2
                    color: Qt.alpha(ws.tone, 0.11)
                    opacity: area.containsMouse && !cell.on ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                }
                Grid {
                    id: content
                    anchors.centerIn: parent
                    columns: ws.vertical ? 1 : 4
                    spacing: Theme.spaceXs
                    verticalItemAlignment: Grid.AlignVCenter
                    horizontalItemAlignment: Grid.AlignHCenter
                    Text {
                        visible: cell.number
                        text: String(cell.modelData.id)
                        color: cell.on ? Theme.accentText : cell.modelData.urgent ? Theme.warning : cell.busy || area.containsMouse ? ws.tone : Qt.alpha(ws.dim, 0.6)
                        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: cell.on || cell.busy ? Font.DemiBold : Font.Normal; features: { "tnum": 1 } }
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }
                    Rectangle {   // number off, nothing to show: occupancy as a dot
                        visible: !cell.number
                        width: Theme.spaceS; height: Theme.spaceS; radius: width / 2
                        color: cell.on ? Theme.accentText : cell.modelData.urgent ? Theme.warning : cell.busy ? ws.tone : Qt.alpha(ws.dim, 0.45)
                    }
                    Repeater {
                        model: cell.icons ? cell.tops.slice(0, ws.maxIcons) : []
                        IconImage {
                            required property string modelData
                            implicitSize: Theme.glyphS
                            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData)?.icon ?? "", "application-x-executable")
                        }
                    }
                    Text {   // more apps than icons
                        visible: cell.icons && cell.tops.length > ws.maxIcons
                        text: "+" + (cell.tops.length - ws.maxIcons)
                        color: cell.on ? Theme.accentText : ws.dim
                        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
                    }
                }
                Rectangle {   // needs attention: a small amber mark on the cell's corner
                    visible: cell.modelData.urgent && !cell.on
                    width: Theme.spaceXs + 2; height: width; radius: width / 2
                    color: Theme.warning
                    anchors { top: parent.top; right: parent.right; margins: 1 }
                }
                MouseArea {
                    id: area
                    Accessible.role: Accessible.Button
                    Accessible.name: "Workspace " + cell.modelData.id
                    Accessible.onPressAction: cell.modelData.activate()
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: cell.modelData.activate()
                    onWheel: w => ws.step(w.angleDelta.y)
                }
                ToolTipText { shown: area.containsMouse; text: ws.tip(cell.modelData) }
            }
        }

        Item {   // new workspace
            visible: ws.adds
            implicitWidth: ws.track - Theme.spaceXs; implicitHeight: implicitWidth
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: addArea.pressed ? Qt.alpha(ws.tone, 0.18) : addArea.containsMouse ? Qt.alpha(ws.tone, 0.11) : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animFast } }
            }
            Text {
                anchors.centerIn: parent
                text: "\u{F0415}"
                color: addArea.containsMouse ? ws.tone : ws.dim
                font { family: Theme.iconFont; pixelSize: Theme.glyphS }
            }
            MouseArea {
                id: addArea
                Accessible.role: Accessible.Button
                Accessible.name: "New workspace"
                Accessible.onPressAction: ws.addOne()
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ws.addOne()
            }
        }
    }
}
