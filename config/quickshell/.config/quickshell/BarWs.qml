import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick

// Workspaces of one monitor, across a horizontal bar or down a vertical one, straight on the bar's ground. What a
// workspace looks like:
//   empty       a faint number, no ground
//   with apps   a quiet capsule: its number, then small icons of its apps (they stay with their number)
//   current     an accent badge under the number, springing from one to the next like the island; with apps the
//               capsule is lit too. When you are working on another screen the badge is only an outline
//   urgent      an amber badge that breathes a few times, then stays
//   pointed at  a lit capsule (and its windows in a tooltip); pressed it sinks a little
// Settings (the item's `cfg`): `numbers` (off: a dot, or the icons alone, the current one outlined), `icons`, `empty`.
// Click goes there, scroll steps through them. A + at the end (Settings > Workspaces > New workspace button, dynamic
// workspaces only) opens the lowest free workspace on this screen and goes there.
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
    readonly property int size: Math.min(thickness - Theme.spaceM, Theme.iconMedium + Theme.spaceXs)   // a capsule's thickness
    readonly property int badge: size - Theme.spaceXs                                                   // the number's disc in it
    readonly property bool here: monitor?.focused ?? true                                               // you are working on this screen
    function round(side) { return Theme.radius === 0 ? 0 : side / 2 }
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
        if (t.length === 0) return "Workspace " + w.id + ", empty"
        const rows = t.slice(0, 6).map(x => "\u2022 " + String(x.title || appOf(x)).slice(0, 48))
        return "Workspace " + w.id + (w.urgent ? ", needs attention" : w.hasFullscreen ? ", full screen" : "") + "\n" + rows.join("\n") + (t.length > 6 ? "\n+" + (t.length - 6) + " more" : "")
    }

    implicitWidth: flow.implicitWidth
    implicitHeight: flow.implicitHeight

    Rectangle {   // the current one's mark: under its number or dot, or round the whole capsule when it has only icons
        id: thumb
        z: 1
        readonly property Item at: { ws.built; return cells.itemAt(ws.current) }   // itemAt() doesn't notify: `built` re-asks
        readonly property rect mark: at?.mark ?? Qt.rect(0, 0, 0, 0)
        readonly property bool outline: !ws.here || (at?.bare ?? false)
        readonly property real damping: Math.min(1, Theme.islandDamping + 0.22)
        visible: at !== null
        x: flow.x + (at?.x ?? 0) + mark.x; y: flow.y + (at?.y ?? 0) + mark.y
        width: mark.width; height: mark.height
        radius: ws.round(Math.min(width, height))
        color: outline ? Qt.alpha(Theme.barAccent, 0) : Theme.barAccent
        border { width: outline ? 1.5 : 0; color: ws.here ? Theme.barAccent : Qt.alpha(Theme.barAccent, 0.75) }
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        Behavior on x { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on y { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on width { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
        Behavior on height { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: thumb.damping; mass: Theme.islandMass; epsilon: 0.25 } }
    }

    Grid {
        id: flow
        z: 2   // the numbers over the badge
        anchors.centerIn: parent
        // one row or one column: only `columns` is set (setting rows too adds spacing for empty rows)
        columns: ws.vertical ? 1 : Math.max(1, visibleChildren.filter(c => c.width > 0).length)
        spacing: Theme.spaceXs / 2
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
                readonly property bool number: ws.showNumbers
                readonly property bool bare: !number && icons        // icons alone: nothing for the badge to sit under
                readonly property bool urgent: modelData.urgent && !on
                readonly property color ink: urgent ? Themes.textOn(Theme.warning, Theme.c)
                    : on && ws.here ? Theme.accentText : on ? Theme.barAccent : busy || area.containsMouse ? ws.tone : Qt.alpha(ws.dim, 0.75)
                // where the badge goes, in this cell
                readonly property rect mark: bare ? Qt.rect(0, 0, width, height)
                    : Qt.rect(content.x + head.x, content.y + head.y, head.width, head.height)
                readonly property int tail: icons ? Theme.spaceS : 0   // room after the last icon, so the round end clears it

                implicitWidth: ws.vertical ? ws.size : bare ? content.implicitWidth + 2 * Theme.spaceS : Math.max(ws.size, content.implicitWidth + Theme.spaceXs + tail)
                implicitHeight: !ws.vertical ? ws.size : bare ? content.implicitHeight + 2 * Theme.spaceS : Math.max(ws.size, content.implicitHeight + Theme.spaceXs + tail)
                scale: area.pressed ? Theme.pressScale : 1
                Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
                Behavior on implicitWidth { enabled: Theme.animate && !ws.vertical; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
                Behavior on implicitHeight { enabled: Theme.animate && ws.vertical; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }

                Rectangle {   // the capsule: only where there are apps, or under the pointer
                    anchors.fill: parent
                    z: -1
                    radius: ws.round(ws.size)
                    color: Qt.alpha(ws.tone, area.containsMouse ? 0.18 : !cell.busy ? 0 : cell.on ? 0.15 : 0.08)
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }
                Grid {
                    id: content
                    x: ws.vertical || !cell.icons ? (parent.width - width) / 2 : cell.bare ? Theme.spaceS : Theme.spaceXs / 2
                    y: !ws.vertical || !cell.icons ? (parent.height - height) / 2 : cell.bare ? Theme.spaceS : Theme.spaceXs / 2
                    columns: ws.vertical ? 1 : Math.max(1, visibleChildren.filter(c => c.width > 0).length)   // no more than there are: spare ones add spacing
                    spacing: Theme.spaceXs
                    verticalItemAlignment: Grid.AlignVCenter
                    horizontalItemAlignment: Grid.AlignHCenter
                    Item {   // the number, or a dot for it
                        id: head
                        visible: !cell.bare
                        width: cell.number ? Math.max(ws.badge, digits.implicitWidth + Theme.spaceS) : ws.badge * 0.7
                        height: cell.number ? ws.badge : ws.badge * 0.7
                        Rectangle {   // needs attention
                            id: alarm
                            visible: cell.urgent
                            anchors.fill: parent
                            radius: ws.round(height)
                            color: Theme.warning
                            SequentialAnimation on opacity {
                                running: cell.urgent && Theme.animate
                                loops: 4
                                NumberAnimation { to: 0.7; duration: Theme.pulse; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1; duration: Theme.pulse; easing.type: Easing.InOutSine }
                            }
                        }
                        Text {
                            id: digits
                            visible: cell.number
                            anchors.centerIn: parent
                            text: String(cell.modelData.id)
                            color: cell.ink
                            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: cell.on || cell.busy ? Font.DemiBold : Font.Medium; features: { "tnum": 1 } }
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        Rectangle {   // a ring when empty, filled with windows on it
                            visible: !cell.number && !cell.on && !cell.urgent
                            anchors.centerIn: parent
                            width: Theme.spaceS; height: width; radius: ws.round(width)
                            color: cell.busy ? cell.ink : "transparent"
                            border { width: cell.busy ? 0 : 1.5; color: cell.ink }
                        }
                    }
                    Repeater {
                        model: cell.icons ? cell.tops.slice(0, ws.maxIcons) : []
                        IconImage {
                            required property string modelData
                            implicitSize: Theme.glyph
                            opacity: cell.on || cell.urgent || area.containsMouse ? 1 : 0.8
                            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData)?.icon ?? "", "application-x-executable")
                        }
                    }
                    Text {   // more apps than icons
                        visible: cell.icons && cell.tops.length > ws.maxIcons
                        text: "+" + (cell.tops.length - ws.maxIcons)
                        color: ws.dim
                        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
                    }
                }
                Rectangle {   // icons alone and needs attention: the mark goes round them
                    visible: cell.bare && cell.urgent
                    anchors.fill: parent
                    radius: ws.round(ws.size)
                    color: "transparent"
                    border { width: 1.5; color: Theme.warning }
                }
                MouseArea {
                    id: area
                    Accessible.role: Accessible.Button
                    Accessible.name: "Workspace " + cell.modelData.id + (cell.on ? ", current" : cell.urgent ? ", needs attention" : cell.busy ? "" : ", empty")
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
            implicitWidth: ws.size; implicitHeight: ws.size
            Rectangle {
                anchors.fill: parent
                radius: ws.round(width)
                scale: addArea.pressed ? Theme.pressScale : 1
                color: addArea.containsMouse ? Qt.alpha(ws.tone, 0.18) : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animFast } }
            }
            Text {
                anchors.centerIn: parent
                text: "\u{F0415}"
                color: addArea.containsMouse ? ws.tone : Qt.alpha(ws.dim, 0.75)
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
                onWheel: w => ws.step(w.angleDelta.y)
            }
            ToolTipText { shown: addArea.containsMouse; text: "New workspace" }
        }
    }
}
