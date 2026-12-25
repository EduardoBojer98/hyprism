import Quickshell
import QtQuick

// Launcher part: the results / browse panel under the search pill: the question before some actions, home, clipboard,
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
    // no staged arrival: the launcher is opened too often to wait for, so the panel comes with the field
    // as tall as its content, never past the dock (the home view scrolls then); a style with `fill` keeps one height
    readonly property real natural: keys.height + (Launcher.preset?.pane || Launcher.view === "apps" || Launcher.view === "clip" ? 460   // Panel: one height, so nothing jumps
          : Launcher.view === "home" ? home.implicitHeight + Theme.spaceS
          : Launcher.spot ? (spotView.count === 0 ? 150 : Math.min(440, Math.max(64, spotView.contentHeight + Theme.spaceS)))
          : resultsView.count === 0 ? 150   // room for the empty state
          : Math.min(440, Math.max(64, resultsView.contentHeight + Theme.spaceS * 2)))
    // a style's `fill` holds for the browsing views; suggestions and results
    // stay as tall as they are (no empty sheet under them)
    readonly property bool filled: Launcher.look.fill > 0 && (Launcher.view === "apps" || Launcher.view === "clip")
    height: Math.max(0, filled ? Math.round(Launcher.room * Launcher.look.fill) : Math.min(natural, Launcher.room))

    // Asking before an action marked "ask first": it takes the place of the lists. Enter or its button runs it, Esc goes back
    Rectangle {
        id: confirmBox
        visible: Launcher.confirmFor !== null
        anchors { centerIn: parent; verticalCenterOffset: -keys.height / 2 }
        width: ask.width + Theme.spaceXl * 2
        height: ask.height + Theme.spaceXl * 2
        radius: Launcher.corner
        color: Launcher.bare ? Launcher.surface : "transparent"   // Launchpad has no sheet under it
        Column {
            id: ask
            anchors.centerIn: parent
            spacing: Theme.spaceL
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (Launcher.confirmFor?.title ?? "") + "?"
                color: Theme.text
                font { family: Launcher.rowFont; pixelSize: Theme.fontHeading; weight: Font.DemiBold }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.spaceS
                PillButton { text: "Cancel  Esc"; Accessible.name: "Cancel"; onClicked: { Launcher.confirmFor = null; Launcher.field.forceActiveFocus() } }
                PillButton { primary: true; text: (Launcher.confirmFor?.title ?? "") + "  \u21B5"; Accessible.name: Launcher.confirmFor?.title ?? ""; onClicked: Launcher.confirm() }
            }
        }
    }

    Flickable {
        id: homeFlick
        anchors { left: parent.left; right: detail.left; top: parent.top; bottom: parent.bottom; bottomMargin: keys.height }
        visible: Launcher.view === "home" && !Launcher.confirmFor
        clip: true
        // the arrows keep the selected one in sight
        Connections {
            target: Launcher
            function onHomeIndexChanged() {
                const r = Launcher.byPointer ? null : home.place(Launcher.homeIndex)
                if (r) homeFlick.contentY = Math.max(0, Math.min(r.y - Theme.spaceXl, Math.max(homeFlick.contentY, r.y + r.height + Theme.spaceS - homeFlick.height)))
            }
        }
        contentHeight: home.implicitHeight + Theme.spaceS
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
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left; right: detail.left; bottomMargin: keys.height }
    }

    LauncherDetail {
        id: detail
        readonly property bool shown: Launcher.pane && !Launcher.confirmFor
        visible: width > 0
        clip: true
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right; bottomMargin: keys.height }
        width: shown ? Math.round(Launcher.look.width * 0.37) : 0
    }

    LauncherResults {
        id: resultsView
        anchors { fill: parent; margins: Theme.spaceS; bottomMargin: keys.height }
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
            anchors { left: parent.left; right: modelData === spotView || modelData === homeFlick ? detail.left : parent.right; bottom: keys.top; leftMargin: 1; rightMargin: 1 }
        }
    }

    // the foot: what is selected, and the few keys worth knowing, Enter's first
    Item {
        id: keys
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        visible: Launcher.hints
        height: visible ? 40 : 0
        Rectangle { width: parent.width; height: 1; color: Theme.stroke; opacity: 0.6 }
        Text {
            anchors { left: parent.left; leftMargin: Theme.spaceM + Theme.spaceS; right: capRow.left; rightMargin: Theme.spaceL; verticalCenter: parent.verticalCenter }
            text: Launcher.view === "apps" ? Launcher.appGrid.length + (Launcher.appGrid.length === 1 ? " app" : " apps")
                : Launcher.picked?.more ? Launcher.picked.subtitle : Launcher.picked?.title ?? ""
            elide: Text.ElideRight
            color: Theme.subtext
            font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
        }
        Row {
            id: capRow
            visible: !Launcher.confirmFor   // the question's buttons say their keys
            anchors { right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
            spacing: Theme.spaceL
            Repeater {
                model: Launcher.view === "clip" ? [["Paste", "\u21B5"], ["Pin", "Ctrl P"], ["Remove", "Del"], ["Next tab", "Tab"]]
                     : (Launcher.picked || Launcher.view === "apps" && Launcher.appGrid.length ? [[Launcher.picked?.more ? "Show" : Launcher.verb, "\u21B5"]] : [])
                       .concat(Config.launcher.quickLook && Launcher.selectedPath() ? [["Preview", "Ctrl Y"]] : [])
                       .concat(Launcher.view === "home" && Launcher.homeOffset("quick") > 1 ? [["Open by number", "Alt 1\u2013" + Launcher.homeOffset("quick")]] : [])
                       .concat([["Next tab", "Tab"]])
                Row {
                    required property var modelData
                    spacing: Theme.spaceS
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[0]
                        color: modelData[1] === "\u21B5" ? Theme.text : Theme.subtext
                        font { family: Launcher.rowFont; pixelSize: Theme.fontCaption; weight: modelData[1] === "\u21B5" ? Font.DemiBold : Font.Normal }
                    }
                    KeyHint { anchors.verticalCenter: parent.verticalCenter; text: modelData[1] }
                }
            }
        }
    }
}
