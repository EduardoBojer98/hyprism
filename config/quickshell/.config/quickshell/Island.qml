import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "bar/items/clock/format.js" as Format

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
    readonly property string openView: IslandState.screen === screen?.name ? IslandState.view : ""   // any open view on this screen
    readonly property string side: openView ? IslandState.side : ""
    readonly property string view: side === "center" ? openView : ""   // the central island's own
    readonly property string name: screen?.name ?? ""

    // your bar layout: the island draws the middle list, the satellites the two ends
    readonly property var layout: Theme.barLayoutFor(name)
    readonly property var leftItems: layout.start.filter(i => BarItems.settings(i).enabled !== false)   // hidden in Settings > Menu Bar
    readonly property var rightItems: {
        const own = layout.end.filter(i => BarItems.settings(i).enabled !== false)
        // tablet mode: the on-screen keyboard's button, unless your bar has one
        const all = layout.start.concat(layout.center, layout.end)
        return Inputs.tablet && Osk.installed && !all.some(i => BarItems.base(i) === "osk") ? ["osk"].concat(own) : own
    }

    PanelWindow {
        id: win
        screen: root.screen
        visible: Theme.barShownOn(root.screen)
        WlrLayershell.namespace: "qs-island"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: root.openView ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"
        anchors { top: true; left: true; right: true }
        exclusiveZone: Theme.barHeight
        implicitHeight: Theme.barMargin + Theme.panelMaxHeight + Theme.ccTile + Theme.spaceXl * 2   // the tallest view (the Control Center) and its shadow; fixed, so the surface never resizes
        mask: Region { item: pill; Region { item: left } Region { item: right } }

        // the grab starts a moment after the island opens: started in the same frame as the keyboard focus change,
        // Hyprland cleared it at once
        property bool grabbing: false
        Timer { id: grabLater; interval: 60; onTriggered: win.grabbing = root.openView !== "" }
        Connections { target: root; function onOpenViewChanged() { if (root.openView) grabLater.restart(); else win.grabbing = false } }
        HyprlandFocusGrab {
            windows: [win]
            active: win.grabbing && !Osk.visible   // a tap on the on-screen keyboard is not a click outside
            onCleared: IslandState.close()
        }

        Item {
            id: keys
            focus: true
            // an open panel's body takes the keys first (Up / Down / Enter in its lists), then Escape and the arrows
            Keys.onPressed: e => { if ([chost, left.host, right.host].find(h => h.want)?.key(e)) e.accepted = true }
            Keys.onEscapePressed: e => { if (![chost, left.host, right.host].find(h => h.want)?.key(e)) IslandState.close() }
            Keys.onLeftPressed: IslandState.step(-1)
            Keys.onRightPressed: IslandState.step(1)
            // the notification centre: Up / Down reach its cards
            // (any other view: not accepted here, or onPressed above would never see them)
            Keys.onDownPressed: e => { if (root.view === "notifications") NotificationCenter.step(keys, true); else e.accepted = false }
            Keys.onUpPressed: e => { if (root.view === "notifications") NotificationCenter.step(keys, false); else e.accepted = false }
            Connections {
                target: root
                function onOpenViewChanged() { if (root.openView) keys.forceActiveFocus() }
            }
        }

        // ---- a panel grown out of its pill: the body of WeatherView / ControlCenterView / SystemView / KeyboardView / ClaudeView, as
        // wide as it is and as tall as it is up to Theme.panelMaxHeight (then it scrolls). `side` says which pill it is in.
        component Hosted: Item {
            id: h
            required property string side
            readonly property bool want: root.side === side && IslandState.hosted.includes(root.openView)
            property string name
            readonly property string wanted: want ? root.openView : ""
            onWantedChanged: if (wanted) name = wanted
            property Item cur: null   // the loader showing the current view; the others stay built (hidden) so a reopen costs nothing
            implicitWidth: cur?.item ? cur.item.implicitWidth : 0
            // the Control Center may be a tile taller: its default content then fits without scrolling
            implicitHeight: cur?.item ? Math.min(cur.item.implicitHeight, Theme.panelMaxHeight + (h.name === "controlcenter" ? Theme.ccTile : 0)) : 0
            function key(e) { return want && cur?.item ? cur.item.key(e) : false }
            opacity: want ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: h.want ? Theme.islandFadeIn : Theme.islandFadeOut } }
            visible: opacity > 0
            Flickable {
                id: fl
                anchors.fill: parent
                clip: true
                contentWidth: h.cur?.width ?? 0
                contentHeight: h.cur?.height ?? 0
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                Repeater {
                    model: ["weather", "controlcenter", "system", "keyboard", "claude"]
                    Loader {
                        id: ld
                        required property string modelData
                        required property int index
                        readonly property bool mine: h.name === modelData
                        property bool used: false   // opened once: the view stays loaded from then on
                        onMineChanged: if (mine) { used = true; h.cur = ld }
                        visible: mine
                        // built unseen one after another soon after start, so even the first open is as quick as the rest
                        Timer { running: true; interval: Theme.startQuiet + ld.index * Theme.warmFor; onTriggered: ld.used = true }
                        active: used
                        source: ({ weather: "WeatherView.qml", controlcenter: "ControlCenterView.qml", system: "SystemView.qml", keyboard: "KeyboardView.qml", claude: "ClaudeView.qml" })[modelData]
                        onLoaded: {
                            item.shown = Qt.binding(() => h.want && ld.mine)
                            item.close.connect(IslandState.close)
                            if (modelData === "controlcenter") item.host = ControlCenter.view
                        }
                    }
                }
            }
            Rectangle {   // more below: a fade into the pill
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: Theme.islandPad
                visible: fl.contentHeight > fl.height + 1 && !fl.atYEnd
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(Theme.islandGround, 0) }
                    GradientStop { position: 1; color: Theme.islandGround }
                }
            }
            // the tip sits in a full-size Item: a Loader with a size stretches its item to it, and the tip became a panel-sized box
            Loader { active: h.name === "controlcenter" && h.want; anchors.fill: parent; sourceComponent: Item { ControlCenterHint {} } }
        }

        // ---- satellites: the same notch at each end of the top edge; the one holding the item that opened a panel
        // grows into it (the left keeps its left edge, the right its right edge, in both placements) -----------------
        component Satellite: Item {
            id: sat
            required property string sideName
            readonly property string islandSide: sideName
            readonly property string islandScreen: root.name
            readonly property alias host: hosted
            readonly property bool atEdge: Config.bar.pillsAtEdge === true   // flush with the screen's side, square on that side
            property var items: []
            readonly property bool grown: root.side === sideName && hosted.want
            readonly property bool ready: grown && hosted.implicitWidth > 0
            visible: items.length > 0
            y: 0
            width: ready ? hosted.implicitWidth : row.implicitWidth + 2 * Theme.islandWingPad
            height: ready ? hosted.implicitHeight : Theme.islandNotch
            x: atEdge ? (sideName === "left" ? 0 : win.width - width)
                      : (sideName === "left" ? Theme.barMargin + Theme.islandEar : win.width - width - Theme.barMargin - Theme.islandEar)
            property real corner: grown ? Theme.islandRadius : Theme.islandNotchRadius
            readonly property real damping: grown ? Theme.islandDamping : Math.min(1, Theme.islandDamping + 0.22)
            Behavior on width { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: sat.damping; mass: Theme.islandMass; epsilon: 0.25 } }
            Behavior on height { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: sat.damping; mass: Theme.islandMass; epsilon: 0.25 } }
            Behavior on corner { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: sat.damping; mass: Theme.islandMass; epsilon: 0.1 } }
            RectangularShadow {
                anchors.fill: parent
                radius: sat.corner
                blur: 34
                offset.y: 12
                spread: -6
                color: Qt.rgba(0, 0, 0, sat.grown ? 0.38 : 0)
                Behavior on color { ColorAnimation { duration: Theme.islandDepth } }
            }
            Notch { r: sat.corner; edge: sat.atEdge ? sat.sideName : "" }
            Row {
                id: row
                anchors.centerIn: parent
                enabled: !sat.grown
                opacity: sat.grown ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: sat.grown ? Theme.islandHide : Theme.islandRevealIn } }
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
            ClippingRectangle {   // the body's corners follow the pill's
                anchors.fill: parent
                color: "transparent"
                topLeftRadius: 0; topRightRadius: 0
                bottomLeftRadius: sat.corner; bottomRightRadius: sat.corner
                Hosted { id: hosted; side: sat.sideName; anchors.fill: parent }
            }
        }
        Satellite { id: left; sideName: "left"; items: root.leftItems }
        Satellite { id: right; sideName: "right"; items: root.rightItems }
        readonly property var edges: [left.visible ? [left.x, left.width] : null, [pill.x, pill.width],
                                      right.visible ? [right.x, right.width] : null].filter(s => s)
        onEdgesChanged: Anchor.setEdges(root.name, edges)
        Component.onCompleted: Anchor.setEdges(root.name, edges)

        // ---- the island ----------------------------------------------------------------------------------------
        Item {
            id: pill
            readonly property bool open: root.view !== ""
            readonly property Item target: root.view === "media" ? media : root.view === "calendar" ? calendar : root.view === "notifications" ? notes : chost.want ? chost : collapsed
            width: open && target.implicitWidth > 0 ? target.implicitWidth : collapsed.implicitWidth
            height: open && target.implicitHeight > 0 ? target.implicitHeight : Theme.islandNotch
            x: (win.width - width) / 2
            y: 0
            property real corner: open ? Theme.islandRadius : Theme.islandNotchRadius

            // collapsing is firmer than opening: it settles without bouncing below its own size
            readonly property real damping: open ? Theme.islandDamping : Math.min(1, Theme.islandDamping + 0.22)
            Behavior on width { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: pill.damping; mass: Theme.islandMass; epsilon: 0.25 } }
            Behavior on height { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: pill.damping; mass: Theme.islandMass; epsilon: 0.25 } }
            Behavior on corner { enabled: Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: pill.damping; mass: Theme.islandMass; epsilon: 0.1 } }

            RectangularShadow {
                anchors.fill: bg
                radius: bg.r
                blur: 34
                offset.y: 12
                spread: -6
                color: Qt.rgba(0, 0, 0, pill.open ? 0.38 : 0)
                Behavior on color { ColorAnimation { duration: Theme.islandDepth } }
            }
            // the notch: flush with the top edge, joined to it by two concave ears, rounded below
            Item {
                id: bg
                anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
                width: Math.max(Theme.islandNotch, parent.width)
                height: Math.max(Theme.islandNotch * 0.8, parent.height)
                readonly property real r: Math.min(pill.corner, height / 2, width / 2)
                Notch { r: pill.corner }
            }

            Item {
                id: stage
                anchors.fill: bg
                clip: true

                // ---- collapsed: the middle list in order. The first media, clock, date and notifications are the island's
                // own parts (each only as wide as it needs); any other item or copy is drawn as in a pill ---------------
                Item {
                    id: collapsed
                    readonly property string islandSide: "center"   // IslandState finds the pill a clicked item sits in by these
                    readonly property string islandScreen: root.name
                    readonly property var natives: ["media", "clock", "date", "notifications"]
                    // the list as drawn, and the clock always (it is what morphs into the calendar)
                    readonly property var parts: {
                        const out = []
                        for (const i of root.layout.center) {
                            if (BarItems.settings(i).enabled === false) continue   // hidden in Settings > Menu Bar
                            out.push(i)
                        }
                        if (!out.some(o => BarItems.base(o) === "clock") && !clockHidden) out.unshift("clock")
                        return out
                    }
                    // the clock is in the layout but every copy is hidden: no time in the pill (the element stays for the calendar)
                    readonly property bool clockHidden: {
                        const c = root.layout.center.filter(i => BarItems.base(i) === "clock")
                        return c.length > 0 && c.every(i => BarItems.settings(i).enabled === false)
                    }
                    function first(kind) { return parts.find(o => BarItems.base(o) === kind) ?? kind }
                    // what the clock shows, from its own settings. The time travels into the panels, so it stands apart from
                    // the date; a format of your own, or a clock without the time, is one text here and the time stays out
                    readonly property var clockFmt: Format.patterns(BarItems.settings(first("clock")), BarItems.clockDefaults(first("clock"), root.layout))
                    readonly property bool clockWhole: clockFmt.custom || clockFmt.time === ""
                    readonly property date now: tick.date
                    SystemClock { id: tick; precision: Format.ticksSeconds(collapsed.clockFmt.all) ? SystemClock.Seconds : SystemClock.Minutes }
                    readonly property bool hasMedia: IslandState.media && parts.some(o => BarItems.base(o) === "media")
                    readonly property bool playing: Sys.player?.isPlaying ?? false
                    readonly property bool shown: !pill.open
                    property Item clockPart
                    property Item mediaPart
                    function find() {
                        clockPart = null; mediaPart = null
                        for (let n = 0; n < rep.count; n++) {
                            const it = rep.itemAt(n)
                            if (!it?.own) continue
                            if (it.kind === "clock") clockPart = it
                            else if (it.kind === "media") mediaPart = it
                        }
                    }
                    // with a player the time sits on the screen's centre line: the shorter side of the clock is padded;
                    // without one the island doesn't keep an empty side just for symmetry
                    readonly property real before: clockPart ? clockPart.x : 0
                    readonly property real after: clockPart ? row.implicitWidth - clockPart.x - clockPart.width : 0
                    readonly property real padL: hasMedia ? Math.max(0, after - before) : 0
                    readonly property real padR: hasMedia ? Math.max(0, before - after) : 0
                    readonly property real lead: hasMedia && parts[0] && BarItems.base(parts[0]) === "media" ? 0 : Theme.islandWingPad
                    readonly property real trail: natives.includes(BarItems.base(parts[parts.length - 1])) ? 0 : Theme.islandWingPad
                    // where the shared elements sit while collapsed, from this box's left edge
                    readonly property real artX: row.x + (mediaPart?.x ?? 0) + 12 + 11
                    readonly property real timeX: row.x + (clockPart ? clockPart.x + clockPart.timeX : 0)
                    implicitWidth: lead + padL + row.implicitWidth + padR + trail
                    width: implicitWidth
                    height: Theme.islandNotch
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
                        property string label
                        property string kind              // its item: your click, right-click, scroll and tooltip apply here too
                        property string tip: label
                        readonly property var cfg: BarItems.settings(collapsed.first(kind))
                        signal activated(int button)
                        signal scrolled(int delta)
                        function act(button) {
                            Anchor.take(ind, Theme.barEdge, undefined)
                            if (!BarActions.run(button === Qt.RightButton ? cfg.rightClick : cfg.click)) activated(button)
                        }
                        default property alias content: inner.data
                        height: collapsed.height
                        Rectangle {
                            anchors { fill: parent; topMargin: 6; bottomMargin: 6 }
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
                            acceptedButtons: (typeof ind.cfg.rightClick === "string" ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton) | (ind.kind === "media" ? Qt.MiddleButton : 0)
                            onClicked: m => { if (m.button === Qt.MiddleButton) ind.activated(m.button); else ind.act(m.button) }
                            onWheel: w => { const d = w.angleDelta.y > 0 ? 1 : -1; if (!BarActions.run(ind.cfg.scroll, d)) ind.scrolled(d) }
                        }
                        Loader {   // the hint exists only while the pointer rests on it
                            anchors.fill: parent
                            active: area.containsMouse && collapsed.shown && ind.cfg.tooltip !== false
                            sourceComponent: ToolTipText { shown: true; text: ind.tip }
                        }
                        Accessible.role: Accessible.Button
                        Accessible.name: ind.label
                        Accessible.onPressAction: ind.act(Qt.LeftButton)
                    }
                    Row {
                        id: row
                        x: collapsed.lead + collapsed.padL
                        Repeater {
                            id: rep
                            model: collapsed.parts
                            onItemAdded: collapsed.find()
                            onItemRemoved: collapsed.find()
                            Item {
                                id: part
                                required property string modelData
                                required property int index
                                readonly property string kind: BarItems.base(modelData)
                                readonly property bool own: collapsed.parts.findIndex(o => BarItems.base(o) === kind) === index
                                readonly property real timeX: ld.item?.timeX ?? width / 2   // a clock: the middle of its time
                                width: ld.item && ld.item.present !== false ? ld.item.width : 0   // not `visible`: hidden, an item measures as empty
                                height: collapsed.height
                                Loader {
                                    id: ld
                                    sourceComponent: (part.own ? ({ media: mediaWing, clock: clockPlate, date: datePlate, notifications: bell })[part.kind] : null) ?? other
                                    Component {
                                        id: other
                                        BarWidget {
                                            y: (collapsed.height - height) / 2
                                            kind: part.modelData
                                            monitor: root.monitor
                                            tone: Theme.islandInk
                                            dim: Theme.islandDim
                                            family: Theme.font
                                            thickness: Theme.islandHeight
                                        }
                                    }
                                }
                            }
                        }
                    }
                    // the player's cover and its audio bars
                    Component {
                        id: mediaWing
                        Indicator {
                            label: "Media player"
                            kind: "media"
                            tip: (collapsed.playing ? "Playing: " : "Paused: ") + Sys.track
                            onScrolled: d => d > 0 ? Sys.player?.previous() : Sys.player?.next()
                            implicitWidth: collapsed.hasMedia ? 12 + 22 + 10 + wave.width + 12 : 0
                            width: implicitWidth
                            onActivated: b => b === Qt.MiddleButton ? Sys.player?.togglePlaying() : IslandState.toggle("media", root.name)
                            // audio activity: four bars in the accent, moving only while it plays (flat and dim when paused)
                            Item {
                                id: wave
                                x: 12 + 22 + 10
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
                                        color: collapsed.playing ? Theme.islandInk : Theme.islandFaint
                                    }
                                }
                            }
                        }
                    }
                    // the time (drawn by the shared timeEl) with the date before or after it; opens the calendar
                    Component {
                        id: clockPlate
                        Indicator {
                            id: plate
                            label: "Calendar"
                            kind: "clock"
                            tip: Qt.formatDateTime(collapsed.now, "dddd d MMMM yyyy")
                            width: words.width + 2 * Theme.islandWingPad
                            onActivated: IslandState.toggle("calendar", root.name)
                            readonly property var fmt: collapsed.clockFmt
                            readonly property bool dated: !collapsed.clockWhole && fmt.date !== ""
                            readonly property bool timeFirst: cfg.first === "time"
                            readonly property string gap: (typeof cfg.separator === "string" ? cfg.separator : "  ").replace(/ /g, "\u00A0")   // plain spaces at an end have no width
                            readonly property string date: dated ? Qt.formatDateTime(collapsed.now, fmt.date) : ""
                            readonly property real timeX: words.x + slot.x + slot.width / 2
                            component Words: Text {
                                visible: text !== ""
                                height: collapsed.height; verticalAlignment: Text.AlignVCenter
                                color: Theme.islandDim
                                font { family: Theme.font; pixelSize: Theme.islandLabel; weight: Font.Medium; features: { "tnum": 1 } }
                            }
                            Row {
                                id: words
                                x: Theme.islandWingPad
                                Words { text: plate.dated && !plate.timeFirst ? plate.date + plate.gap : "" }
                                Item { id: slot; width: collapsed.clockWhole ? 0 : time.implicitWidth; height: 1 }
                                Words { text: plate.dated && plate.timeFirst ? plate.gap + plate.date : "" }
                                Words {
                                    text: collapsed.clockWhole && plate.fmt.all !== "" ? Qt.formatDateTime(collapsed.now, plate.fmt.all) : ""
                                    color: Theme.islandInk
                                    font { family: Theme.displayFont; pixelSize: Theme.islandTime }
                                }
                            }
                        }
                    }
                    // the date; it fades with the collapsed parts (the time itself travels) and opens the calendar too
                    Component {
                        id: datePlate
                        Indicator {
                            label: "Calendar"
                            kind: "date"
                            tip: "Today: " + Qt.formatDate(Sys.now, "dddd d MMMM yyyy")
                            width: dateText.implicitWidth + 16
                            onActivated: IslandState.toggle("calendar", root.name)
                            Text {
                                id: dateText
                                anchors.centerIn: parent
                                text: Qt.formatDate(Sys.now, "ddd d MMM")
                                color: Theme.islandDim
                                font { family: Theme.font; pixelSize: Theme.islandLabel; weight: Font.Medium }
                            }
                        }
                    }
                    // notifications, the one bell of the top edge. Filled when there are some, crossed out in
                    // Do Not Disturb, a Focus mode's icon while one is on; the unread count beside it. Opens the centre
                    Component {
                        id: bell
                        Indicator {
                            label: Notifications.unread > 0 ? Notifications.unread + " unread notifications" : "Notifications"
                            kind: "notifications"
                            width: Theme.islandWingPad + bells.implicitWidth + Theme.islandWingPad
                            onActivated: IslandState.toggle("notifications", root.name)
                            Row {
                                id: bells
                                anchors { right: parent.right; rightMargin: Theme.islandWingPad; verticalCenter: parent.verticalCenter }
                                spacing: 5
                                BellIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    tone: Notifications.unread > 0 && !Notifications.dnd ? Theme.islandAccent : Theme.islandInk
                                }
                                Text {
                                    visible: Notifications.unread > 0 && !Notifications.dnd
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Notifications.unread > 9 ? "9+" : Notifications.unread
                                    color: Theme.islandAccent
                                    font { family: Theme.font; pixelSize: Theme.islandLabel; weight: Font.DemiBold; features: { "tnum": 1 } }
                                }
                            }
                        }
                    }
                }

                Hosted { id: chost; side: "center"; anchors.horizontalCenter: parent.horizontalCenter; width: implicitWidth; height: implicitHeight }
                IslandMedia { id: media; shown: root.view === "media"; anchors.horizontalCenter: parent.horizontalCenter; width: implicitWidth; height: implicitHeight }
                IslandNotifications { id: notes; shown: root.view === "notifications"; anchors.horizontalCenter: parent.horizontalCenter; width: implicitWidth; height: implicitHeight }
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
                    cy: st === "hero" ? media.artSlot.y + media.artSlot.height / 2 : st === "chip" ? calendar.artChip.y + 13 : Theme.islandNotch / 2
                    size: st === "hero" ? media.artSlot.width : st === "chip" ? 26 : 22
                    chip: st === "chip"
                    width: size; height: size
                    x: stage.width / 2 + cx - size / 2
                    y: cy - size / 2
                    opacity: Sys.player && (collapsed.hasMedia || root.view === "media") && root.view !== "notifications" && !chost.want ? 1 : 0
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
                                PauseAnimation { duration: cover.st === "hero" ? Theme.islandGlowDelay : 0 }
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
                    readonly property string st: root.view === "calendar" ? "hero" : root.view === "media" || root.view === "notifications" ? "chip" : "pill"
                    readonly property Item chipSlot: root.view === "notifications" ? notes.timeChip : media.timeChip
                    readonly property Item chipView: root.view === "notifications" ? notes : media
                    readonly property real big: calendar.bigTime / Theme.islandTime
                    cx: st === "hero" ? calendar.timeSlot.x + time.implicitWidth * big / 2 - calendar.width / 2
                        : st === "chip" ? chipSlot.x + chipSlot.width - time.implicitWidth / 2 - chipView.width / 2
                        : collapsed.timeX - collapsed.width / 2
                    cy: st === "hero" ? calendar.timeSlot.y + calendar.timeSlot.height / 2 : st === "chip" ? chipSlot.y + chipSlot.height / 2 : Theme.islandNotch / 2
                    size: st === "hero" ? big : 1
                    chip: st === "chip"
                    opacity: chost.want || (st === "pill" && (collapsed.clockHidden || collapsed.clockWhole)) ? 0 : 1   // a panel in the island has no clock
                    width: time.implicitWidth; height: time.implicitHeight
                    x: stage.width / 2 + cx - width / 2
                    y: cy - height / 2
                    Text {
                        id: time
                        anchors.centerIn: parent
                        scale: timeEl.size
                        text: Qt.formatDateTime(collapsed.now, collapsed.clockFmt.time || (Config.bar.clock24 ? "HH:mm" : "h:mm"))
                        color: timeEl.st === "chip" ? Theme.islandDim : Theme.islandInk
                        font { family: Theme.displayFont; pixelSize: Theme.islandTime; weight: Font.Medium; letterSpacing: 0.2; features: { "tnum": 1 } }
                        Behavior on color { ColorAnimation { duration: Theme.islandTint } }
                    }
                }
            }
        }
    }
}
