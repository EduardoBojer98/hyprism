import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Shapes

// The one popup framework: a floating panel that opens right beside the bar or dock item that was
// clicked (Anchor), or, from a keyboard shortcut, in its usual place on the monitor the pointer is
// on; always kept inside that monitor and clear of the bar and dock. It moves the theme's way
// (Theme.enter / exit / curve / travel / startScale) out of the trigger's side, and never blocks
// input: it takes clicks and keys from the first frame, and lets go of them the moment it closes. It takes the keyboard while
// open; Esc or a click outside closes it, on any monitor. Used by the launcher, clipboard, and other quick panels.
//
//   CursorPopup { id: p; name: "launcher"; boxWidth: 640; boxHeight: content.implicitHeight   (its natural height)
//                 SomeContent { id: content; anchors.fill: parent } }
//   p.show() / p.hide() / p.toggle()
Scope {
    id: popup

    property string name: "popup"              // layer namespace: qs-<name> (blurred by Hyprland)
    property int boxWidth: 600
    property bool springWidth: false           // a width change while open springs (the launcher's detail pane); off: it snaps
    property int boxHeight: 400
    property string placement: "cursor"        // see place() below
    property bool free: false                  // never beside or hanging from a bar or dock item, even when opened from one (the launcher)
    property bool open: false
    property real dim: 0                       // 0..1: darken the rest of the screen while open
    property bool darkScrim: false             // keep the dim full strength in light themes too (Launchpad)
    readonly property bool visible: open || box.opacity > 0 || warming
    // prewarm: once, soon after the shell starts, the window is mapped for a moment, invisible and taking no input, so
    // its surface, shaders, glyphs and icons are ready and the first real open is as quick as every later one
    property bool prewarm: false
    property bool warming: false
    Timer {
        running: popup.prewarm
        interval: Theme.startQuiet + Array.from(name).reduce((a, c) => a + c.charCodeAt(0), 0) % 6 * Theme.warmFor   // popups warm one after another
        // a window mapping drops Hyprland's focus grab, which would close an open island or popup: wait until none is open
        onTriggered: if (popup.open) return; else if (Popups.current || IslandState.view !== "") restart(); else {
            popup.targetScreen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            popup.warming = true
            warmEnd.start()
        }
    }
    Timer { id: warmEnd; interval: Theme.warmFor; onTriggered: popup.warming = false }
    property var targetScreen: Quickshell.screens[0]
    property real cursorX: 0                   // pointer, in the target monitor's logical pixels
    property real cursorY: 0
    property Item focusItem                    // gets keyboard focus on open
    default property alias content: scroll.flickableData
    readonly property alias box: box
    readonly property alias overlay: overlay

    signal opened()
    signal closed()

    readonly property int edge: Theme.spaceM
    // room the bar takes on each side (the theme decides the edge), plus a gap
    readonly property int topReserve: Theme.reserveTop + edge
    readonly property int bottomReserve: Theme.reserveBottom + edge
    readonly property int leftReserve: Theme.reserveLeft + edge
    readonly property int rightReserve: Theme.reserveRight + edge
    readonly property string barEdge: Theme.barEdge
    // opened from a bar or dock item: that item, in the screen's logical pixels, and its edge
    property var anchorRect: null
    property string anchorEdge: barEdge
    readonly property string fromEdge: anchorRect ? anchorEdge : barEdge   // the side it moves out of
    // with the island (redesign D17): a panel under the top edge hangs from it as one black notch with the island and
    // grows down on the island's spring, instead of floating below the bar
    readonly property bool hangs: (anchorRect ? anchorEdge === "top" && !["strip", "half", "column", "fullscreen"].includes(placement)
                                                              : barEdge === "top" && ["top", "topLeft", "topRight"].includes(placement))
    // the black shape it hangs from: the pill or island holding the clicked item, or for a shortcut the one on its
    // side ([x, width] on the screen, Anchor.edges). It grows out of that shape's bottom, leaving it in view
    readonly property var seg: {
        if (!hangs) return null
        const list = Anchor.edges[targetScreen?.name ?? ""] ?? []
        if (!list.length) return null
        const W = targetScreen?.width ?? 0
        const ax = anchorRect ? anchorRect.x + anchorRect.width / 2 : placement === "topLeft" ? 0 : placement === "topRight" ? W : W / 2
        return list.find(s => ax >= s[0] && ax <= s[0] + s[1])
            ?? (placement === "topLeft" ? list[0] : placement === "topRight" ? list[list.length - 1] : list.find(s => Math.abs(s[0] + s[1] / 2 - W / 2) < 2) ?? null)
    }
    readonly property real hangY: seg ? Theme.islandNotch : 0
    // The outline of a panel hanging under a shape spanning pl..pr (in the panel's x): y = 0 is the shape's bottom.
    // Where the panel reaches past the shape, its top corners round off and a concave fillet joins it to the shape's
    // side; where the shape reaches past the panel, ears join them; the shape's own bottom corners are squared.
    function outline(w, h, pl, pr) {
        const rp = Theme.islandNotchRadius, e = Theme.islandEar
        // the pill's corner is filled by a flatter arc than its own, so the two overlap: no hairline where they meet
        const rw = rp * 1.35
        const r = Math.max(0, Math.min(box.radius, w / 2, h / 2))
        const f = v => Math.round(v * 100) / 100
        let d = "", end = ""
        if (pl > 0) {
            const t = Math.max(0, Math.min(e, pl / 2, h - r)), ee = Math.max(0, Math.min(e, rp, pl - t))
            d = `M 0 ${f(t)} A ${f(t)} ${f(t)} 0 0 1 ${f(t)} 0 L ${f(pl - ee)} 0 A ${f(ee)} ${f(ee)} 0 0 0 ${f(pl)} ${f(-ee)} `
              + `L ${f(pl)} ${f(-rp)} A ${rw} ${rw} 0 0 0 ${f(pl + rp)} 0 `
            end = `L 0 ${f(t)} Z`
        } else if (pl > -rp) {
            d = `M ${f(pl)} 0 L ${f(pl)} ${f(-rp)} A ${rw} ${rw} 0 0 0 ${f(pl + rp)} 0 `
            end = "L 0 0 Z"
        } else {
            const ee = Math.max(0, Math.min(e, -pl - rp))
            d = `M ${f(-ee)} 0 `
            end = `L 0 ${f(ee)} A ${f(ee)} ${f(ee)} 0 0 0 ${f(-ee)} 0 Z`
        }
        if (pr < w) {
            const t = Math.max(0, Math.min(e, (w - pr) / 2, h - r)), ee = Math.max(0, Math.min(e, rp, w - pr - t))
            d += `L ${f(pr - rp)} 0 A ${rw} ${rw} 0 0 0 ${f(pr)} ${f(-rp)} L ${f(pr)} ${f(-ee)} A ${f(ee)} ${f(ee)} 0 0 0 ${f(pr + ee)} 0 `
               + `L ${f(w - t)} 0 A ${f(t)} ${f(t)} 0 0 1 ${f(w)} ${f(t)} `
        } else if (pr < w + rp) {
            d += `L ${f(pr - rp)} 0 A ${rw} ${rw} 0 0 0 ${f(pr)} ${f(-rp)} L ${f(pr)} 0 L ${f(w)} 0 `
        } else {
            const ee = Math.max(0, Math.min(e, pr - rp - w))
            d += `L ${f(w + ee)} 0 A ${f(ee)} ${f(ee)} 0 0 0 ${f(w)} ${f(ee)} `
        }
        d += `L ${f(w)} ${f(h - r)} A ${f(r)} ${f(r)} 0 0 1 ${f(w - r)} ${f(h)} L ${f(r)} ${f(h)} A ${f(r)} ${f(r)} 0 0 1 0 ${f(h - r)} `
        return d + end
    }
    // tallest a panel can be on its screen, between the bar and dock. Callers needn't cap boxHeight with it:
    // a taller panel scrolls inside its frame (scroll bar, a fade at the cut edge, the focused control kept in view)
    readonly property int maxHeight: (targetScreen?.height ?? 1000) - Theme.reserveTop - Theme.reserveBottom - edge * 2
    // Where the box goes. "top" / "topLeft" / "topRight" mean "beside the bar": under a top bar,
    // above a bottom bar, next to a side rail (Left = its top end, Right = its bottom end).
    // Other placements: "fullscreen", "center" (a fifth down the screen), "cursor" (around the pointer).
    function place(w, h, W, H) {
        const p = placement, l = leftReserve, r = W - w - rightReserve, t = topReserve, b = H - h - bottomReserve
        const cx = (W - w) / 2
        const fit = (v, lo, hi) => Math.max(lo, Math.min(v, Math.max(lo, hi)))
        // beside the clicked item, centred on it along its edge (large launcher layouts keep their own place)
        if (anchorRect && !["strip", "half", "column", "fullscreen"].includes(p)) {
            const a = anchorRect, g = Theme.popupGap
            if (anchorEdge === "top") return [fit(a.x + a.width / 2 - w / 2, l, r), Math.max(a.y + a.height, Theme.reserveTop) + g]
            if (anchorEdge === "bottom") return [fit(a.x + a.width / 2 - w / 2, l, r), Math.min(a.y, H - Theme.reserveBottom) - g - h]
            if (anchorEdge === "left") return [Math.max(a.x + a.width, Theme.reserveLeft) + g, fit(a.y + a.height / 2 - h / 2, t, b)]
            return [Math.min(a.x, W - Theme.reserveRight) - g - w, fit(a.y + a.height / 2 - h / 2, t, b)]
        }
        if (p === "center") return [cx, Math.max(t, H * 0.2)]
        if (p === "fullscreen") return [cx, Math.max(t, H * 0.1)]   // a large centred sheet over a dark screen
        if (p === "strip") return [0, Theme.reserveTop]
        if (p === "half") return [W - w - Theme.reserveRight, Theme.reserveTop]
        if (p === "column") return [Theme.reserveLeft, Theme.reserveTop]
        if (p === "corner") return [l, b]
        if (p === "island") return [cx, b]
        if (p === "top" || p === "topLeft" || p === "topRight") {
            if (barEdge === "left" || barEdge === "right") {
                const x = barEdge === "left" ? l : r
                return [x, p === "topLeft" ? t : p === "top" ? (H - h) / 2 : b]
            }
            const x = p === "top" ? cx : p === "topLeft" ? l : r
            return [x, barEdge === "bottom" ? b : t]
        }
        return [Math.max(l, Math.min(cursorX - w / 2, r)), Math.max(t, Math.min(cursorY - 28, b))]
    }

    // [x, y, height]: place() for a height capped to the room between bar and dock, kept on the screen
    function frame(w, h, W, H) {
        if (hangs) {   // from the bottom of its pill or island (or the very top), down to the dock
            h = Math.min(h, H - Theme.reserveBottom - edge - hangY)
            // flush with its pill: under the right pill the right edges line up, under the left pill the left ones,
            // under the island it is centred, so the panel continues the pill's side instead of stepping past it
            let x = place(w, h, W, H)[0]
            if (seg) {
                const mid = seg[0] + seg[1] / 2
                x = mid > W * 0.6 ? seg[0] + seg[1] - w : mid < W * 0.4 ? seg[0] : mid - w / 2
            }
            return [Math.max(0, Math.min(x, W - w)), hangY, h]
        }
        const flush = ["strip", "half", "column", "fullscreen"].includes(placement)   // edge-to-edge layouts
        // opened from a bottom bar it sits popupGap above the bar, not edge: the cap must leave it that room
        const below = flush ? 0 : anchorRect && anchorEdge === "bottom" ? Theme.popupGap : edge
        const lo = Theme.reserveTop, hi = H - Theme.reserveBottom - below
        h = Math.min(h, hi - lo - (flush ? 0 : edge))
        const at = place(w, h, W, H), y = Math.max(lo, at[1])
        return [Math.max(0, Math.min(at[0], W - w)), y, Math.max(0, Math.min(h, hi - y))]
    }

    function show() {
        if (!free && Anchor.fresh && Anchor.screen) {   // clicked in the bar or dock: open there, now
            targetScreen = Anchor.screen
            anchorRect = Anchor.rect
            anchorEdge = Anchor.edge
            Anchor.at = 0
            open = true
            opened()
        } else if (free) {   // centred on the pointer's monitor: Hyprland's focused one follows the mouse, so no round trip
            anchorRect = null
            targetScreen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            cursorX = targetScreen.width / 2
            cursorY = targetScreen.height / 3
            open = true
            opened()
        } else {
            anchorRect = null
            locating = true
            locate.running = true
        }
    }
    // a close while Hyprland is still being asked where the pointer is cancels the open
    property bool locating: false
    function hide() { locating = false; if (open) { open = false; closed() } }
    onOpenChanged: {
        if (open) { Popups.claim(popup); Anchor.opened(name, targetScreen) } else { Popups.release(popup); Anchor.closed(name) }
        if (open) { scroll.contentY = 0; hang(); takeFocus() }
    }
    function takeFocus() { (focusItem ?? box).forceActiveFocus() }
    // the panel's own surface (its first child, a Glass) steps aside for the notch while it hangs
    function hang() { const g = scroll.contentItem.children[0]; if (g && g.hung !== undefined) g.hung = hangs }
    onHangsChanged: hang()
    onTargetScreenChanged: if (open) Anchor.opened(name, targetScreen)
    function dismiss() { hide() }
    function toggle() { if (open || locating) hide(); else show() }

    // Pointer position and monitor layout from Hyprland, in one call
    Process {
        id: locate
        command: ["sh", "-c", "printf '{\"cursor\":%s,\"monitors\":%s}' \"$(hyprctl -j cursorpos)\" \"$(hyprctl -j monitors)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!popup.locating) return
                popup.locating = false
                let target = null, x = 0, y = 0
                try {
                    const d = JSON.parse(text)
                    for (const m of d.monitors) {
                        const rotated = m.transform % 2 === 1
                        const w = (rotated ? m.height : m.width) / m.scale
                        const h = (rotated ? m.width : m.height) / m.scale
                        if (d.cursor.x >= m.x && d.cursor.x < m.x + w && d.cursor.y >= m.y && d.cursor.y < m.y + h) {
                            target = Quickshell.screens.find(s => s.name === m.name) ?? null
                            x = d.cursor.x - m.x
                            y = d.cursor.y - m.y
                        }
                    }
                } catch (e) {}
                popup.targetScreen = target ?? Quickshell.screens[0]
                popup.cursorX = target ? x : popup.targetScreen.width / 2
                popup.cursorY = target ? y : popup.targetScreen.height / 3
                // from a shortcut: beside this panel's own bar item on that monitor, as if it were clicked
                const own = Anchor.find(popup.name, popup.targetScreen)
                if (own && !popup.free) { popup.anchorRect = own.rect; popup.anchorEdge = own.edge }
                popup.open = true
                popup.opened()
            }
        }
    }

    PanelWindow {
        id: win
        screen: popup.targetScreen
        visible: popup.visible
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "qs-" + popup.name
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: popup.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        // while closing, the window still shows the fade but takes no input at all
        mask: Region { item: popup.open ? catcher : null }
        MouseArea { id: catcher; Accessible.ignored: true; anchors.fill: parent; enabled: popup.open; onClicked: popup.hide() }   // click outside
        Rectangle {   // optional dimmed screen behind the box
            anchors.fill: parent
            visible: popup.dim > 0
            color: "black"
            opacity: popup.open ? popup.dim * (Theme.light && !popup.darkScrim ? 0.6 : 1) : 0
            Behavior on opacity { NumberAnimation { duration: popup.open ? Theme.enter : Theme.exit } }
        }

        Item {
            id: box
            // hanging from a pill wider than the panel: as wide as the pill, so the two read as one shape (D21)
            width: popup.seg ? Math.max(popup.boxWidth, Math.round(popup.seg[1])) : popup.boxWidth
            // only while open: the first frame of an open takes its width at once, so nothing grows in from the last size
            Behavior on width { enabled: popup.springWidth && popup.open && Theme.animate; SpringAnimation { spring: Theme.islandSpring; damping: Theme.islandDamping; mass: Theme.islandMass; epsilon: 0.25 } }
            readonly property var at: popup.frame(width, popup.boxHeight, win.width, win.height)
            x: at[0]
            y: at[1]
            height: at[2]
            // taller than the room: the content scrolls inside the panel's frame, with a fade at the cut edge
            readonly property bool overflow: popup.boxHeight > height + 1
            // the panel surface's own corner (its first child, usually a Glass)
            readonly property real radius: scroll.contentItem.children[0]?.radius ?? Theme.radiusPanel
            // out of the trigger's side: travel + start scale + fade on the theme's curve; out faster than in.
            // Only transform and opacity move, so it stays on the compositor's fast path at 120 Hz.
            property real t: popup.open ? 1 : 0
            // opened from a keyboard shortcut (no clicked item): it's used too often to wait for, so only a quick
            // fade and a slight grow in place, no travel; motion off still means none
            readonly property bool keyed: !popup.anchorRect
            readonly property bool hangs: popup.hangs
            // hanging: the notch grows down over the content like the island opening; out quicker and without bounce
            property real grow: popup.open ? 1 : 0
            Behavior on grow {
                enabled: box.hangs && Theme.animate
                SpringAnimation { spring: Theme.islandSpring; damping: Math.min(1, Theme.islandDamping + 0.12); mass: Theme.islandMass; epsilon: 0.002 }
            }
            readonly property real shown: popup.seg ? height * grow : Math.max(Theme.islandNotch, height * grow)
            Behavior on t { NumberAnimation { duration: box.keyed ? (popup.open ? (popup.free ? Theme.instantIn : Theme.quickIn) : Theme.quickOut)
                                                        : popup.open ? Theme.enter : Theme.exit
                                              easing.type: popup.open ? Easing.BezierSpline : Theme.easing
                                              easing.bezierCurve: Theme.curve } }
            // warming: drawn, but too faint to see (at 0 Qt would skip drawing it, and nothing would be warmed)
            opacity: popup.warming && !popup.open ? 0.002 : hangs && popup.open ? 1 : Math.min(1, t * 1.6)
            readonly property real off: keyed || hangs ? 0 : (1 - t) * Theme.travel
            readonly property real sc: hangs ? 1 : keyed ? (Theme.moves ? 0.97 + 0.03 * t : 1) : Theme.startScale + (1 - Theme.startScale) * t
            transform: [
                Scale {
                    origin.x: popup.fromEdge === "left" ? 0 : popup.fromEdge === "right" ? box.width : box.width / 2
                    origin.y: popup.fromEdge === "top" ? 0 : popup.fromEdge === "bottom" ? box.height : box.height / 2
                    xScale: box.sc; yScale: box.sc
                },
                Translate {
                    x: popup.fromEdge === "left" ? -box.off : popup.fromEdge === "right" ? box.off : 0
                    y: popup.fromEdge === "top" ? -box.off : popup.fromEdge === "bottom" ? box.off : 0
                }
            ]

            MouseArea { anchors.fill: parent; z: -2 }   // clicks inside don't close
            PopupDepth { visible: !box.hangs; anchors.fill: parent; z: -1; radius: box.radius }
            RectangularShadow {   // hanging: a soft shadow under the notch, none above (it is the screen's edge)
                visible: box.hangs
                z: -1
                width: box.width; height: box.shown
                radius: box.radius
                blur: 34; offset.y: 12; spread: -6
                color: Qt.rgba(0, 0, 0, 0.38)
            }
            Notch { visible: box.hangs && !popup.seg; z: -1; h: box.shown; r: box.radius }
            Shape {   // hanging from a pill: grown out of its bottom
                visible: box.hangs && popup.seg !== null
                z: -1
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillColor: Theme.islandGround
                    PathSvg { path: popup.seg ? popup.outline(box.width, box.shown, popup.seg[0] - box.x, popup.seg[0] + popup.seg[1] - box.x) : "" }
                }
            }

            Item {
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: box.hangs ? box.shown : parent.height
                clip: box.hangs
                // hanging: the content shows once the notch has opened most of the way
                opacity: box.hangs ? Math.max(0, (box.t - 0.3) / 0.7) : 1
                // cut to the panel's rounded shape while it scrolls (a plain clip would square the corners)
                layer.enabled: box.overflow && box.radius > 0
                layer.effect: MultiEffect { maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }

                Flickable {
                    id: scroll
                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: popup.boxHeight
                    clip: box.overflow
                    interactive: box.overflow
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: GlassScrollBar {}
                }
                MoreBelow { flick: scroll; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: Theme.spaceXl }
                MoreBelow {   // and "more above", the same fade turned over
                    flick: scroll
                    visible: scroll.contentY > 1
                    rotation: 180
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: Theme.spaceXl
                }
            }
            Rectangle { id: shape; anchors.fill: parent; radius: box.radius; visible: false; layer.enabled: box.overflow }
            Rectangle {   // the frame's edge where the content is cut off
                visible: box.overflow
                anchors.fill: parent
                z: 5
                radius: box.radius
                color: "transparent"
                border { color: Theme.stroke; width: Theme.line }
            }
            PopupDepth { visible: !box.hangs; anchors.fill: parent; z: 10; over: true }

            // keep the keyboard's place in view: Tab or the arrows into a row below the cut scroll to it
            readonly property Item focused: Window.activeFocusItem
            onFocusedChanged: {
                let p = focused
                while (p && p !== box) p = p.parent
                // the focused row was rebuilt or removed (a list changed): back to the panel, so Escape still works
                if (!p) { if (popup.open) Qt.callLater(popup.takeFocus); return }
                if (!overflow) return
                const y = focused.mapToItem(scroll.contentItem, 0, 0).y, pad = Theme.spaceXl
                if (y < scroll.contentY + pad) scroll.contentY = Math.max(0, y - pad)
                else if (y + focused.height > scroll.contentY + height - pad)
                    scroll.contentY = Math.min(scroll.contentHeight - height, y + focused.height - height + pad)
            }
            Keys.onEscapePressed: popup.hide()
        }

        // over everything, the whole screen: a caller's own layer (the launcher's Quick Look) via `parent: popup.overlay`
        Item { id: overlay; anchors.fill: parent; z: 50 }
        // the keyboard goes into the panel on open, so Escape always reaches the box
        onVisibleChanged: if (visible) popup.takeFocus()
    }

    // the catcher above only covers this monitor; Hyprland reports clicks on the others
    HyprlandFocusGrab {
        windows: [win]
        active: popup.open
        onCleared: popup.hide()
    }

}
