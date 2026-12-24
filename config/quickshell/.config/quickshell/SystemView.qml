import QtQuick
import QtQuick.Layouts

// The system monitor, host-agnostic (the island grows it out of the pill of the bar item that opened it): how the
// computer is doing in one sentence, then one of two pages. Overview fits without scrolling: the vitals, network,
// battery, fans and the busiest apps. Details has every other reading and scrolls.
//
//   (✓)  Everything is fine
//        On for 2h 10m · Balanced power mode
//   Processor  Memory / Graphics  Storage      <- SystemTile
//   Wi-Fi … Battery … Fans …
//   Busiest apps                 Open btop++
//   (More details)      ⚙ System monitor settings
Item {
    id: v
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // an action asks the surface to go (the foot, the task manager)
    property bool details: false
    onShownChanged: if (shown) { details = false; scroll.contentY = 0 }   // always opens on the overview

    readonly property int pad: Theme.spaceL
    readonly property var verdict: Sensors.verdict
    readonly property color tone: verdict.flag ? Sensors.flagTone(verdict.flag) : Theme.success
    // what is not the page: the sentence, the foot and the gaps between
    readonly property real chrome: pad + Theme.spaceS + head.implicitHeight + foot.implicitHeight + col.spacing * 2

    implicitWidth: Theme.panelWide
    implicitHeight: Math.min(Theme.panelMaxHeight, chrome + body.implicitHeight)

    Keys.onPressed: e => { if (key(e)) e.accepted = true }   // also while one of its buttons has the focus
    function key(event) {   // the arrows scroll a page that is taller than the surface
        const by = ({ [Qt.Key_Down]: 1, [Qt.Key_Up]: -1 })[event.key]
        if (!by || !scroll.interactive) return false
        scroll.contentY = Math.max(0, Math.min(scroll.contentHeight - scroll.height, scroll.contentY + by * Theme.rowHeight * 2))
        return true
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: v.pad }
        spacing: Theme.spaceM

        PanelPart {
            id: head
            shown: v.shown; order: 0
            RowLayout {
                width: parent.width
                spacing: Theme.spaceM
                Rectangle {
                    implicitWidth: 40; implicitHeight: 40
                    radius: Theme.radius === 0 ? 0 : height / 2
                    color: Qt.alpha(v.tone, 0.16)
                    Text { anchors.centerIn: parent; text: v.verdict.flag ? "\u{F0026}" : "\u{F012C}"; color: v.tone; font { family: Theme.iconFont; pixelSize: Theme.fontHeading } }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: v.verdict.text; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontTitle; weight: Font.DemiBold } }
                    Text { visible: text !== ""; Layout.fillWidth: true; elide: Text.ElideRight; text: v.verdict.sub; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } } }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(body.implicitHeight, Theme.panelMaxHeight - v.chrome)
            clip: scroll.interactive   // not on the overview: it would cut a focus ring at the edge
            Flickable {
                id: scroll
                anchors.fill: parent
                contentHeight: body.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height + 1
                Item {
                    id: body
                    width: scroll.width
                    implicitHeight: v.details ? more.implicitHeight : overview.implicitHeight
                    SystemOverview { id: overview; width: parent.width; visible: !v.details; shown: v.shown && !v.details; onClose: v.close() }
                    SystemDetails { id: more; width: parent.width; visible: v.details; shown: v.shown && v.details }
                }
            }
            MoreBelow { flick: scroll; ground: Theme.islandGround; height: Theme.spaceXl; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
        }

        PanelPart {
            id: foot
            shown: v.shown; order: 5
            Item {
                width: parent.width
                implicitHeight: settings.implicitHeight
                height: implicitHeight
                Chip {
                    anchors { left: parent.left; leftMargin: -Theme.spaceXs; verticalCenter: parent.verticalCenter }
                    icon: v.details ? "\u{F0141}" : "\u{F0142}"
                    label: v.details ? "Overview" : "More details"
                    onClicked: { v.details = !v.details; scroll.contentY = 0 }
                }
                PanelFoot { id: settings; anchors.right: parent.right; width: implicitWidth; page: "sysmonitor"; label: "Settings"; onActivated: v.close() }
            }
        }
    }
}
