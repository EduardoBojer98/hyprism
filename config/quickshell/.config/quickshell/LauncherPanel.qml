import Quickshell
import QtQuick

// Launcher part: the results / browse panel under the search pill: confirmation strip, home, clipboard,
// apps grid and ranked list, plus the key hints. Used by Launcher.qml; reads state from the Launcher singleton.
Glass {
    id: panel
    readonly property var results: Launcher.spot ? spotView : resultsView
    property alias grid: apps.grid
    property alias clipView: clipView
    strong: true
    flat: Launcher.unified
    color: Launcher.unified || Launcher.bare ? "transparent" : Launcher.surface
    border.width: Launcher.unified || Launcher.bare ? 0 : 1
    radius: Launcher.corner
    visible: Launcher.view !== "search" || Launcher.field.text.trim() !== ""
    // a new view (suggestions, results, apps, clipboard) fades in instead of snapping; typing alone doesn't replay it
    Connections { target: Launcher; function onViewChanged() { if (Launcher.open) swap.restart() } }
    NumberAnimation { id: swap; targets: [homeFlick, clipView, apps, resultsView, spotView]; property: "opacity"; from: 0.25; to: 1; duration: Theme.anim; easing.type: Theme.easing }
    // the panel arrives after the search field, like an island view's parts: a fade and a short rise
    property real rise: 0
    transform: Translate { y: panel.rise }
    Connections { target: Launcher; function onOpenChanged() { if (Launcher.open) { panel.opacity = 0; panel.rise = Theme.moves ? 8 : 0; arrive.restart() } } }
    SequentialAnimation {
        id: arrive
        PauseAnimation { duration: Theme.islandStagger * 2 }
        ParallelAnimation {
            NumberAnimation { target: panel; property: "opacity"; to: 1; duration: Theme.islandFadeIn; easing.type: Theme.easing }
            NumberAnimation { target: panel; property: "rise"; to: 0; duration: Theme.islandFadeIn + Theme.islandStagger; easing.type: Easing.OutQuint }
        }
    }
    // as tall as its content, never past the dock (the home view scrolls then); a style with `fill` keeps one height
    readonly property real natural: keys.height + (Launcher.view === "home" ? home.implicitHeight + Theme.spaceM * 2
          : Launcher.view === "apps" || Launcher.view === "clip" ? 460
          : Launcher.spot ? (spotView.count === 0 ? 150 : Math.min(440, Math.max(Launcher.pane ? 330 : 64, spotView.contentHeight + Theme.spaceS * 2)))
          : resultsView.count === 0 ? 150   // room for the empty state
          : Math.min(440, Math.max(64, resultsView.contentHeight + Theme.spaceS * 2 + (Launcher.confirmFor ? 44 : 0))))
    // a style's `fill` holds for the browsing views; suggestions and results
    // stay as tall as they are (no empty sheet under them)
    readonly property bool filled: Launcher.look.fill > 0 && (Launcher.view === "apps" || Launcher.view === "clip")
    height: Math.max(0, filled ? Math.round(Launcher.room * Launcher.look.fill) : Math.min(natural, Launcher.room))

    // Confirmation strip for actions marked "ask first"
    Rectangle {
        id: confirmBar
        visible: Launcher.confirmFor !== null
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceS }
        height: 36
        radius: Launcher.corner === 0 ? 0 : Theme.radiusSmall
        color: Qt.rgba(Theme.warning.r, Theme.warning.g, Theme.warning.b, 0.16)
        Text {
            anchors { left: parent.left; leftMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
            text: "Run “" + (Launcher.confirmFor?.title ?? "") + "”? Enter to confirm, Esc to cancel"
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.fontSize }
        }
    }

    Flickable {
        id: homeFlick
        anchors { fill: parent; bottomMargin: keys.height }
        visible: Launcher.view === "home" && !Launcher.confirmFor
        clip: true
        contentHeight: home.implicitHeight + Theme.spaceM * 2
        boundsBehavior: Flickable.StopAtBounds
        LauncherHome { id: home }
    }

    // Clipboard history inside Spotlight
    ClipboardView {
        id: clipView
        visible: Launcher.view === "clip"
        plain: true
        anchors { fill: parent; margins: Theme.spaceS; bottomMargin: keys.height }
    }

    LauncherApps {
        id: apps
        anchors { fill: parent; bottomMargin: keys.height }
    }

    LauncherSpotResults {
        id: spotView
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left; right: detail.left; topMargin: Theme.spaceS; bottomMargin: keys.height }
    }

    LauncherDetail {
        id: detail
        readonly property bool shown: Launcher.pane && !Launcher.confirmFor
        visible: width > 0
        clip: true
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right; bottomMargin: keys.height }
        // grows from nothing on the same spring as the sheet's width, so the list beside it narrows smoothly
        width: shown ? Math.round(Launcher.look.width * 0.38) : 0   // of the sheet's final width, not its springing one: one spring, not two stacked
        Behavior on width { enabled: Theme.animate && Launcher.open; SpringAnimation { spring: Theme.islandSpring; damping: Theme.islandDamping; mass: Theme.islandMass; epsilon: 0.25 } }
        opacity: shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: detail.shown ? Theme.enter : Theme.exit } }
    }

    LauncherResults {
        id: resultsView
        anchors { fill: parent; margins: Theme.spaceS; topMargin: confirmBar.visible ? 52 : Theme.spaceS; bottomMargin: keys.height }
    }

    // a cut-off row fades out instead of showing a sliver of icons
    Repeater {
        model: [homeFlick, apps.flick, resultsView, spotView]
        MoreBelow {
            required property var modelData
            z: 1
            flick: modelData
            opacity: modelData.visible ? 1 : 0   // only over the view on show (MoreBelow's own visible: more to scroll)
            ground: Launcher.bare ? "transparent" : Launcher.surface
            anchors { left: parent.left; right: parent.right; bottom: keys.top; leftMargin: 1; rightMargin: 1 }
        }
    }

    // what the keys do, as key caps under the results (Tab cycles Search, Apps, Files, Actions, Clipboard)
    Item {
        id: keys
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        visible: Launcher.hints
        height: visible ? 34 : 0
        Rectangle {   // a hairline over the hints, so they read as the panel's footer
            anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: Theme.spaceM; rightMargin: Theme.spaceM }
            height: 1
            color: Theme.stroke
            opacity: 0.6
        }
        Text {   // the selected result's path or description
            anchors { left: parent.left; leftMargin: Theme.spaceL; right: capRow.left; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
            visible: Launcher.layout !== "prompt" && !Launcher.pane   // the detail pane says it
            text: Launcher.picked?.subtitle ?? ""
            elide: Text.ElideMiddle
            color: Theme.muted
            font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
        }
        Row {
            id: capRow
            anchors { right: parent.right; rightMargin: Theme.spaceL; verticalCenter: parent.verticalCenter }
            spacing: Theme.spaceL
            Repeater {
                model: Launcher.view === "clip" ? [["↑↓", "move"], ["↵", "paste"], ["Del", "remove"], ["Ctrl P", "pin"], ["Esc", "close"]]
                     : Launcher.view === "apps" ? [["←→↑↓", "move"], ["↵", "open"], ["Tab", "mode"], ["Esc", "close"]]
                     : Config.launcher.quickLook && Launcher.selectedPath() ? [["↑↓", "move"], ["↵", "open"], ["Space", "preview"], ["Tab", "mode"], ["Esc", "close"]]
                     : Launcher.view === "search" && Launcher.listModel.length > 4 ? [["↑↓", "move"], ["PgDn", "next group"], ["↵", "open"], ["Tab", "mode"], ["Esc", "close"]]
                     : [["↑↓", "move"], ["↵", "open"], ["Tab", "mode"], ["Esc", "close"]]
                Row {
                    required property var modelData
                    spacing: Theme.spaceXs + 1
                    // prompt (Monolith): written out as a terminal would, [enter] open  [tab] mode
                    readonly property bool typed: Launcher.layout === "prompt"
                    Text {
                        visible: parent.typed
                        anchors.verticalCenter: parent.verticalCenter
                        text: "[" + (({ "↵": "enter", "↑↓": "↑↓", "←→↑↓": "←→↑↓" })[modelData[0]] ?? modelData[0].toLowerCase()) + "]"
                        color: Theme.accent
                        font { family: Theme.monoFont; pixelSize: Theme.fontCaption }
                    }
                    Rectangle {
                        visible: !parent.typed
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(height, cap.implicitWidth + 10); height: cap.implicitHeight + 4
                        radius: Math.min(Theme.radiusSmall, 5)
                        color: Theme.fill
                        Text {
                            id: cap
                            anchors.centerIn: parent
                            text: modelData[0]
                            color: Theme.subtext
                            font { family: Theme.monoFont; pixelSize: Theme.fontCaption - 1 }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.typed && modelData[0] === "Tab" ? "mode" : modelData[1]
                        color: parent.typed ? Theme.subtext : Theme.muted
                        font { family: parent.typed ? Theme.monoFont : Launcher.rowFont; pixelSize: Theme.fontCaption }
                    }
                }
            }
        }
    }
}
