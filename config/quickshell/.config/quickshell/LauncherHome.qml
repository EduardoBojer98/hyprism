import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part: the home view (at most three suggestions: frequent apps, recent items, quick actions).
// Used by LauncherPanel.qml; reads the panel's state from the Launcher singleton.
Column {
    id: home
    visible: Launcher.view === "home" && !Launcher.confirmFor
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceM }
    spacing: Theme.spaceS
    readonly property bool listy: !Launcher.iconHome   // frequent apps as rows, not icons
    readonly property bool plated: Launcher.layout === "grid"   // recent items as icons too
    function has(h) { return Launcher.homeSections.includes(h) }

    // grid (Lumen): the Recent row first, as icons on plates
    LauncherHomeLabel { visible: home.plated && home.has("recent") && Launcher.homeParts.recent.length > 0; text: "Recent" }
    IconGrid { visible: home.plated && home.has("recent"); items: Launcher.homeParts.recent; section: "recent" }

    LauncherHomeLabel { visible: home.has("frequent") && Launcher.homeParts.frequent.length > 0; text: "Frequently used" }
    Repeater {
        model: Launcher.live && home.has("frequent") && home.listy ? Launcher.homeParts.frequent : []
        LauncherHomeRow { required property var modelData; required property int index; item: modelData; at: Launcher.homeOffset("frequent") + index }
    }
    IconGrid { visible: home.has("frequent") && !home.listy; items: Launcher.homeParts.frequent; section: "frequent" }

    LauncherHomeLabel { visible: !home.plated && home.has("recent") && Launcher.homeParts.recent.length > 0; text: "Recent" }
    Repeater {
        model: Launcher.live && home.has("recent") && !home.plated ? Launcher.homeParts.recent : []
        LauncherHomeRow { required property var modelData; required property int index; item: modelData; at: Launcher.homeOffset("recent") + index }
    }

    LauncherHomeLabel { visible: home.has("quick") && Launcher.homeParts.quick.length > 0; text: "Quick actions" }
    // quick actions as chips that wrap, each with its whole name (columns cut them off)
    Flow {
        id: quick
        visible: home.has("quick")
        width: parent.width
        spacing: Theme.spaceS
        Repeater {
            model: Launcher.live && quick.visible ? Launcher.homeParts.quick : []
            LauncherChip { required property var modelData; required property int index; item: modelData; at: Launcher.homeOffset("quick") + index }
        }
    }

    // a centred row of up to 8 icons (two rows in a narrow panel); a few get wider cells instead of a gap at the end
    component IconGrid: Grid {
        id: freq
        property var items: []
        property string section
        readonly property int fits: Math.max(3, Math.min(8, Math.floor(home.width / 80)))
        // more than fit: rows of even length (4 + 4, not 7 + 1)
        readonly property int perRow: Math.max(1, Math.ceil(items.length / Math.max(1, Math.ceil(items.length / fits))))
        readonly property real cell: Math.floor(home.width / Math.max(perRow, Math.min(fits, 6)))
        anchors.horizontalCenter: parent.horizontalCenter
        columns: perRow
        z: 1   // name tooltips over the labels below
        Repeater {
            model: Launcher.live && freq.visible ? freq.items : []
            Item {
                id: app
                required property var modelData
                required property int index
                readonly property int at: Launcher.homeOffset(freq.section) + index
                readonly property bool current: Launcher.homeIndex === at
                width: freq.cell; height: Launcher.spot ? 124 : 104   // room for a two-line name ("Visual Studio Code")
                z: appArea.containsMouse ? 1 : 0
                Rectangle {
                    anchors { fill: parent; margins: 3 }
                    radius: Launcher.corner === 0 ? 0 : Theme.radius
                    color: appArea.containsMouse && !app.current ? Theme.fillHover : Launcher.spot && !app.current ? Theme.fill : "transparent"   // Spotlight: each app a tile
                    LauncherSelection { on: app.current; radius: parent.radius; wash: true }
                }
                Item {
                    id: freqIcon
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.spaceM }
                    width: Launcher.spot ? Math.round(Theme.iconApp * 1.25) : Theme.iconApp; height: width
                    IconImage {
                        anchors.fill: parent
                        visible: !!app.modelData.icon
                        source: app.modelData.icon ? Quickshell.iconPath(app.modelData.icon, "application-x-executable") : ""
                    }
                    Text {   // a recent file, setting or action: its glyph on the plate
                        anchors.centerIn: parent
                        visible: !app.modelData.icon
                        text: app.modelData.glyph ?? ""
                        color: Theme.text
                        font { family: Theme.iconFont; pixelSize: Theme.iconMedium }
                    }
                }
                Text {
                    anchors { left: parent.left; right: parent.right; top: freqIcon.bottom; topMargin: Theme.spaceS; margins: Theme.spaceXs }
                    horizontalAlignment: Text.AlignHCenter
                    id: appName
                    text: app.modelData.title
                    elide: Text.ElideRight
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    color: Theme.text
                    font { family: Launcher.rowFont; pixelSize: Theme.fontLabel }
                }
                ToolTipText { gap: -Theme.spaceS; shown: appArea.containsMouse && appName.truncated; text: app.modelData.title }
                MouseArea { id: appArea; Accessible.role: Accessible.ListItem; Accessible.name: app.modelData.title; Accessible.onPressAction: Launcher.activate(app.modelData); anchors.fill: parent; hoverEnabled: true; onEntered: Launcher.homeIndex = app.at; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: mouse => mouse.button === Qt.RightButton ? Launcher.menuFor(app.modelData, appArea, mouse.x, mouse.y) : Launcher.activate(app.modelData) }
            }
        }
    }
}
