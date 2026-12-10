import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects

// The Dynamic Island of one screen (redesign D1): one persistent layer surface along the top holding the island,
// a smoked-glass object at the top centre, and its satellites, small pills with the bar items of your layout
// (workspaces at the left, tray and status at the right). It replaces the bar.
//
// One object, not popups: IslandState says which view is open; the island's size and corners move on one spring,
// the views' parts fade in turn inside it, and two shared elements travel between states instead of fading:
// the album cover (a chip in the collapsed pill, the hero of the player, a chip again beside the calendar) and the
// time (collapsed figures, a chip beside the player, the calendar's big time). So a click on one of them always
// takes you to its view, whichever view you are in.
//
// The surface never resizes (that would cost a new buffer every frame): it is as tall as the largest view, see-
// through, and takes input only where the island and satellites are (mask). It reserves the collapsed height.
// Outside click (HyprlandFocusGrab) and Escape collapse it; Left / Right step through the views.
Scope {
    id: root
    required property ShellScreen screen
    readonly property HyprlandMonitor monitor: Hyprland.monitors.values.find(m => m.name === screen?.name) ?? null
    readonly property string view: IslandState.screen === screen?.name ? IslandState.view : ""
    readonly property string name: screen?.name ?? ""

    // the satellites: your bar layout without what the island itself shows
    readonly property var layout: Theme.barLayoutFor(name)
    readonly property var own: ["clock", "date", "media"]
    function keep(list) { return list.filter(i => !own.includes(BarItems.base(i))) }
    readonly property var leftItems: keep(layout.start)
    readonly property var rightItems: keep(layout.center.concat(layout.end))

    PanelWindow {
        id: win
        screen: root.screen
        visible: Theme.barShownOn(root.screen)
        WlrLayershell.namespace: "qs-island"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: root.view ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"
        anchors { top: true; left: true; right: true }
        exclusiveZone: Theme.barHeight
        implicitHeight: Theme.barMargin + 460   // the tallest view and its shadow; fixed, so the surface never resizes
        mask: Region { item: pill; Region { item: left } Region { item: right } }

        // the grab starts a moment after the island opens: started in the same frame as the keyboard focus change,
        // Hyprland cleared it at once
        property bool grabbing: false
        Timer { id: grabLater; interval: 60; onTriggered: win.grabbing = root.view !== "" }
        Connections { target: root; function onViewChanged() { if (root.view) grabLater.restart(); else win.grabbing = false } }
        HyprlandFocusGrab {
            windows: [win]
            active: win.grabbing
            onCleared: IslandState.close()
        }

        Item {
            id: keys
            focus: true
            Keys.onEscapePressed: IslandState.close()
            Keys.onLeftPressed: IslandState.step(-1)
            Keys.onRightPressed: IslandState.step(1)
            Connections {
                target: root
                function onViewChanged() { if (root.view) keys.forceActiveFocus() }
            }
        }

        // ---- satellites ----------------------------------------------------------------------------------------
        component Satellite: Item {
            id: sat
            property var items: []
            visible: items.length > 0
            y: Theme.barMargin
            width: row.implicitWidth + 12
            height: Theme.islandHeight
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Theme.islandGround
                border { width: 1; color: Theme.islandRim }
            }
            Row {
                id: row
                anchors.centerIn: parent
                Repeater {
                    model: sat.items
                    BarWidget {
                        required property string modelData
                        anchors.verticalCenter: parent.verticalCenter
                        kind: modelData
                        monitor: root.monitor
                        tone: Theme.islandInk
                        dim: Theme.islandDim
                        family: Theme.font
                        thickness: Theme.islandHeight
                    }
                }
            }
        }
        Satellite { id: left; x: Theme.barMargin; items: root.leftItems }
        Satellite { id: right; x: win.width - width - Theme.barMargin; items: root.rightItems }

        // ---- the island ----------------------------------------------------------------------------------------
        Item {
            id: pill
            readonly property bool open: root.view !== ""
            readonly property Item target: root.view === "media" ? media : root.view === "calendar" ? calendar : collapsed
            width: open ? target.implicitWidth : collapsed.implicitWidth
            height: open ? target.implicitHeight : Theme.islandHeight
            x: (win.width - width) / 2
            y: Theme.barMargin
            property real corner: open ? Theme.islandRadius : Theme.islandHeight / 2

            // collapsing is firmer than opening: it settles without bouncing below its own size
            readonly property real damping: open ? Theme.islandDamping : Math.min(1, Theme.islandDamping + 0.22)
            Behavior on width { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: pill.damping; mass: Theme.islandMass; epsilon: 0.25 } }
            Behavior on height { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: pill.damping; mass: Theme.islandMass; epsilon: 0.25 } }
            Behavior on corner { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: pill.damping; mass: Theme.islandMass; epsilon: 0.1 } }

            RectangularShadow {
                anchors.fill: bg
                radius: bg.radius
                blur: 30
                offset.y: 10
                spread: -4
                color: Qt.rgba(0, 0, 0, pill.open ? 0.42 : 0.26)
                Behavior on color { ColorAnimation { duration: 240 } }
            }
            Rectangle {
                id: bg
                anchors.centerIn: parent
                width: Math.max(Theme.islandHeight, parent.width)
                height: Math.max(Theme.islandHeight * 0.8, parent.height)
                radius: Math.min(pill.corner, height / 2, width / 2)
                color: Theme.islandGround
                border { width: 1; color: Theme.islandRim }
                // light on the top edge: a sheen that fades within the first rows
                Rectangle {
                    anchors { fill: parent; margins: 1 }
                    radius: Math.max(0, parent.radius - 1)
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.07) }
                        GradientStop { position: Math.min(0.5, 30 / Math.max(1, bg.height)); color: "transparent" }
                    }
                }
            }

            Item {
                id: stage
                anchors.fill: bg
                clip: true

                // ---- collapsed: the media indicator (when something plays) and the clock ----------------------------
                Item {
                    id: collapsed
                    readonly property bool hasMedia: Sys.player !== null
                    readonly property bool shown: !pill.open
                    // where the shared elements sit while collapsed, from this box's left edge
                    readonly property real artX: 4 + 7 + 11
                    readonly property real timeX: clockInd.x + timePlace.x + timePlace.width / 2
                    implicitWidth: (hasMedia ? mediaInd.width : 0) + clockInd.width + 8
                    width: implicitWidth
                    height: Theme.islandHeight
                    anchors.horizontalCenter: parent.horizontalCenter
                    opacity: shown ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity {
                        enabled: Theme.animate
                        SequentialAnimation {
                            PauseAnimation { duration: collapsed.shown ? 120 : 0 }
                            NumberAnimation { duration: collapsed.shown ? 200 : 80; easing.type: Easing.OutCubic }
                        }
                    }

                    component Indicator: Item {
                        id: ind
                        property string opens
                        default property alias content: inner.data
                        height: Theme.islandHeight
                        Rectangle {
                            anchors { fill: parent; margins: 4 }
                            radius: height / 2
                            color: area.pressed ? Theme.islandFillStrong : area.containsMouse ? Theme.islandFill : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        Item { id: inner; anchors.fill: parent }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: collapsed.shown
                            onClicked: IslandState.toggle(ind.opens, root.name)
                        }
                        Accessible.role: Accessible.Button
                        Accessible.name: ind.opens === "media" ? "Media player" : "Calendar"
                        Accessible.onPressAction: IslandState.toggle(ind.opens, root.name)
                    }
                    Indicator {
                        id: mediaInd
                        opens: "media"
                        visible: collapsed.hasMedia
                        x: 4
                        width: 7 + 22 + 9 + trackText.width + 14
                        Text {
                            id: trackText
                            x: 7 + 22 + 9
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 168)
                            text: Sys.player?.trackTitle || Sys.player?.identity || ""
                            color: Theme.islandDim
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: 13; weight: Font.Medium }
                        }
                    }
                    Indicator {
                        id: clockInd
                        opens: "calendar"
                        x: collapsed.hasMedia ? mediaInd.x + mediaInd.width : 4
                        width: 14 + dateText.implicitWidth + 8 + timePlace.width + 14
                        Text {
                            id: dateText
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: Qt.formatDate(Sys.now, "ddd d MMM")
                            color: Theme.islandDim
                            font { family: Theme.font; pixelSize: 13; weight: Font.Medium }
                        }
                        Item { id: timePlace; x: dateText.x + dateText.implicitWidth + 8; width: time.implicitWidth; height: parent.height }
                    }
                }

                IslandMedia { id: media; shown: root.view === "media"; anchors.horizontalCenter: parent.horizontalCenter; width: implicitWidth; height: implicitHeight }
                IslandCalendar { id: calendar; shown: root.view === "calendar"; anchors.horizontalCenter: parent.horizontalCenter; width: implicitWidth; height: implicitHeight }

                // ---- shared elements: where each one is in every state, as an offset from the island's centre -------
                component Shared: Item {
                    id: sh
                    property real cx
                    property real cy
                    property real size: 1
                    property bool chip: false          // a small button in an expanded view: hover plate, click opens its view
                    property string opens
                    default property alias content: body.data
                    readonly property real damping: pill.damping
                    Behavior on cx { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: sh.damping; mass: Theme.islandMass; epsilon: 0.1 } }
                    Behavior on cy { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: sh.damping; mass: Theme.islandMass; epsilon: 0.1 } }
                    Behavior on size { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: sh.damping; mass: Theme.islandMass; epsilon: 0.005 } }
                    Behavior on opacity { NumberAnimation { duration: sh.opacity > 0.5 ? Theme.islandFadeOut : Theme.islandFadeIn } }
                    visible: opacity > 0
                    Rectangle {
                        anchors { fill: parent; margins: -5 }
                        radius: height / 2
                        visible: sh.chip
                        color: shArea.pressed ? Theme.islandFillStrong : shArea.containsMouse ? Theme.islandFill : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }
                    Item { id: body; anchors.fill: parent }
                    MouseArea {
                        id: shArea
                        anchors { fill: parent; margins: -5 }
                        enabled: sh.chip
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: IslandState.open(sh.opens, root.name)
                    }
                }

                // the album cover
                Shared {
                    id: cover
                    opens: "media"
                    readonly property string st: root.view === "media" ? "hero" : root.view === "calendar" ? "chip" : "pill"
                    cx: st === "hero" ? media.pad + 70 - media.width / 2
                        : st === "chip" ? calendar.artChip.x + 13 - calendar.width / 2
                        : collapsed.artX - collapsed.width / 2
                    cy: st === "hero" ? media.pad + 70 : st === "chip" ? calendar.artChip.y + 13 : Theme.islandHeight / 2
                    size: st === "hero" ? 140 : st === "chip" ? 26 : 22
                    chip: st === "chip"
                    width: size; height: size
                    x: stage.width / 2 + cx - size / 2
                    y: cy - size / 2
                    opacity: collapsed.hasMedia ? 1 : 0
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Math.max(5, cover.size * 0.15)
                        color: Theme.islandFillStrong
                        Text {   // no cover: a note on the plate
                            anchors.centerIn: parent
                            visible: art.status !== Image.Ready
                            text: "\u{F075A}"
                            color: Theme.islandDim
                            font { family: Theme.iconFont; pixelSize: Math.max(12, cover.size * 0.42) }
                        }
                        Image {
                            id: art
                            anchors.fill: parent
                            source: Sys.player?.trackArtUrl ?? ""
                            sourceSize { width: 280; height: 280 }   // the hero at 2x: sharp at every step of the morph
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                            mipmap: true
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                        }
                    }
                }

                // the time
                Shared {
                    id: timeEl
                    opens: "calendar"
                    readonly property string st: root.view === "calendar" ? "hero" : root.view === "media" ? "chip" : "pill"
                    readonly property real big: 40 / 14
                    cx: st === "hero" ? calendar.timeSlot.x + time.implicitWidth * big / 2 - calendar.width / 2
                        : st === "chip" ? media.timeChip.x + media.timeChip.width - time.implicitWidth / 2 - media.width / 2
                        : collapsed.timeX - collapsed.width / 2
                    cy: st === "hero" ? calendar.timeSlot.y + calendar.timeSlot.height / 2 : st === "chip" ? media.timeChip.y + media.timeChip.height / 2 : Theme.islandHeight / 2
                    size: st === "hero" ? big : 1
                    chip: st === "chip"
                    width: time.implicitWidth; height: time.implicitHeight
                    x: stage.width / 2 + cx - width / 2
                    y: cy - height / 2
                    Text {
                        id: time
                        anchors.centerIn: parent
                        scale: timeEl.size
                        text: Sys.time()
                        color: timeEl.st === "chip" ? Theme.islandDim : Theme.islandInk
                        font { family: Theme.displayFont; pixelSize: 14; weight: Font.DemiBold; features: { "tnum": 1 } }
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                }
            }
        }
    }
}
