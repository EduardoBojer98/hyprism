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
                blur: pill.open ? 34 : 18
                offset.y: pill.open ? 12 : 4
                spread: -6
                color: Qt.rgba(0, 0, 0, pill.open ? 0.34 : 0.22)
                Behavior on color { ColorAnimation { duration: Theme.islandDepth } }
            }
            Rectangle {
                id: bg
                anchors.centerIn: parent
                width: Math.max(Theme.islandHeight, parent.width)
                height: Math.max(Theme.islandHeight * 0.8, parent.height)
                radius: Math.min(pill.corner, height / 2, width / 2)
                color: Theme.islandGround
                border { width: 1; color: Theme.islandRim }
                // accent light washing in from the top while a view is open
                Rectangle {
                    anchors { fill: parent; margins: 1 }
                    radius: Math.max(0, parent.radius - 1)
                    opacity: pill.open ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: Theme.islandGlowIn; easing.type: Theme.easing } }
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.islandGlow }
                        GradientStop { position: 0.55; color: "transparent" }
                    }
                }
                // light on the top edge: a sheen within the first rows, and a brighter hairline where it meets the rim
                Rectangle {
                    anchors { fill: parent; margins: 1 }
                    radius: Math.max(0, parent.radius - 1)
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.055) }
                        GradientStop { position: Math.min(0.5, 22 / Math.max(1, bg.height)); color: "transparent" }
                    }
                }
                Rectangle {
                    anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
                    width: Math.max(0, parent.width - parent.radius * 2); height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 0.5; color: Theme.islandRimTop }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
            }

            Item {
                id: stage
                anchors.fill: bg
                clip: true

                // ---- collapsed: [cover title ≋ | date time], the media part only while a player exists ------------
                Item {
                    id: collapsed
                    readonly property bool hasMedia: Sys.player !== null
                    readonly property bool playing: Sys.player?.isPlaying ?? false
                    readonly property bool shown: !pill.open
                    // where the shared elements sit while collapsed, from this box's left edge
                    readonly property real artX: mediaInd.x + 5 + 12
                    readonly property real timeX: clockInd.x + timePlace.x + timePlace.width / 2
                    implicitWidth: 3 + (hasMedia ? mediaInd.width + sep.width : 0) + clockInd.width + 3
                    width: implicitWidth
                    height: Theme.islandHeight
                    anchors.horizontalCenter: parent.horizontalCenter
                    // out at once, back once the island has nearly shrunk. Timed by hand: a Behavior reads a bound
                    // pause before the binding has caught up, so the content came back while the island was still big
                    visible: opacity > 0
                    NumberAnimation { id: fadeIn; target: collapsed; property: "opacity"; to: 1; duration: Theme.islandRevealIn; easing.type: Theme.easing }
                    NumberAnimation { id: fadeOut; target: collapsed; property: "opacity"; to: 0; duration: Theme.islandHide }
                    Timer { id: revealLater; interval: Theme.islandReveal; onTriggered: { fadeOut.stop(); fadeIn.start() } }
                    onShownChanged: {
                        revealLater.stop(); fadeIn.stop(); fadeOut.stop()
                        if (!Theme.animate) opacity = shown ? 1 : 0
                        else if (shown) revealLater.restart()
                        else fadeOut.start()
                    }

                    component Indicator: Item {
                        id: ind
                        property string opens
                        default property alias content: inner.data
                        height: Theme.islandHeight
                        Rectangle {
                            anchors { fill: parent; margins: 3 }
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
                        x: 3
                        width: 5 + 24 + 9 + trackText.width + 9 + wave.width + 10
                        Text {
                            id: trackText
                            x: 5 + 24 + 9
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 150)
                            text: Sys.player?.trackTitle || Sys.player?.identity || ""
                            color: Theme.islandInk
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: Theme.islandBody; weight: Font.Medium }
                        }
                        // audio activity: four bars in the accent, moving only while it plays (flat and dim when paused)
                        Item {
                            id: wave
                            x: trackText.x + trackText.width + 9
                            anchors.verticalCenter: parent.verticalCenter
                            width: 4 * 2 + 3 * 2; height: 14
                            property real t: 0
                            NumberAnimation on t {
                                running: collapsed.playing && collapsed.shown && Theme.moves
                                from: 0; to: 1; duration: Theme.islandWave; loops: Animation.Infinite
                            }
                            Repeater {
                                model: 4
                                Rectangle {
                                    required property int index
                                    readonly property real amp: collapsed.playing ? 0.35 + 0.65 * Math.abs(Math.sin(Math.PI * 2 * (wave.t + index * 0.27) + index)) : 0.2
                                    x: index * 4; width: 2; radius: 1
                                    height: Math.max(3, wave.height * amp)
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: collapsed.playing ? Theme.islandAccent : Theme.islandFaint
                                }
                            }
                        }
                    }
                    Rectangle {
                        id: sep
                        visible: collapsed.hasMedia
                        x: mediaInd.x + mediaInd.width
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1; height: 14
                        color: Theme.islandFillStrong
                    }
                    Indicator {
                        id: clockInd
                        opens: "calendar"
                        x: collapsed.hasMedia ? sep.x + sep.width : 3
                        width: 11 + dateText.implicitWidth + 7 + timePlace.width + 12
                        Text {
                            id: dateText
                            x: 11
                            anchors.verticalCenter: parent.verticalCenter
                            text: Qt.formatDate(Sys.now, "ddd d MMM")
                            color: Theme.islandDim
                            font { family: Theme.font; pixelSize: Theme.islandBody; weight: Font.Medium }
                        }
                        Item { id: timePlace; x: dateText.x + dateText.implicitWidth + 7; width: time.implicitWidth; height: parent.height }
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
                    cx: st === "hero" ? media.artSlot.x + media.artSlot.width / 2 - media.width / 2
                        : st === "chip" ? calendar.artChip.x + 13 - calendar.width / 2
                        : collapsed.artX - collapsed.width / 2
                    cy: st === "hero" ? media.artSlot.y + media.artSlot.height / 2 : st === "chip" ? calendar.artChip.y + 13 : Theme.islandHeight / 2
                    size: st === "hero" ? media.artSlot.width : st === "chip" ? 26 : 24
                    chip: st === "chip"
                    width: size; height: size
                    x: stage.width / 2 + cx - size / 2
                    y: cy - size / 2
                    opacity: collapsed.hasMedia ? 1 : 0
                    // the cover's own colours glowing softly under it, as the player's hero only. Fixed at the hero's
                    // size, so the blur is drawn once, not on every frame of the morph
                    MultiEffect {
                        readonly property real hero: media.artSlot.width
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 10
                        width: hero * 0.9; height: hero * 0.9
                        source: art
                        visible: opacity > 0 && art.status === Image.Ready
                        opacity: cover.st === "hero" ? 0.55 : 0
                        Behavior on opacity {
                            SequentialAnimation {
                                PauseAnimation { duration: cover.st === "hero" ? 160 : 0 }
                                NumberAnimation { duration: cover.st === "hero" ? Theme.islandHeroGlow : Theme.islandFadeOut; easing.type: Theme.easing }
                            }
                        }
                        blurEnabled: true
                        blur: 1
                        blurMax: 40
                        saturation: 0.3
                        autoPaddingEnabled: true
                    }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Math.max(6, cover.size * 0.14)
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
                            sourceSize { width: 256; height: 256 }   // the hero at 2x: sharp at every step of the morph
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                            mipmap: true
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.islandArtFade } }
                        }
                    }
                }

                // the time
                Shared {
                    id: timeEl
                    opens: "calendar"
                    readonly property string st: root.view === "calendar" ? "hero" : root.view === "media" ? "chip" : "pill"
                    readonly property real big: calendar.bigTime / Theme.islandTime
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
                        font { family: Theme.displayFont; pixelSize: Theme.islandTime; weight: Font.Medium; letterSpacing: 0.2; features: { "tnum": 1 } }
                        Behavior on color { ColorAnimation { duration: Theme.islandTint } }
                    }
                }
            }
        }
    }
}
