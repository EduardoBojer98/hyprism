import QtQuick

// Launcher part: the suggestions before you type. Your most used apps as icons across the top; under them what you
// opened lately, beside your quick actions (which take the whole width when there is nothing recent).
// Used by LauncherPanel.qml; reads the panel's state from the Launcher singleton. The arrows: HomeStep.js.
Column {
    id: home
    visible: Launcher.view === "home" && !Launcher.confirmFor
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceS; topMargin: 0 }
    spacing: Theme.spaceM
    readonly property var parts: Launcher.homeParts
    readonly property bool both: parts.recent.length > 0 && parts.quick.length > 0
    readonly property real half: both ? (width - Theme.spaceS) / 2 : width

    component Heading: Text {
        leftPadding: Theme.spaceM
        bottomPadding: Theme.spaceXs
        color: Theme.subtext
        font { family: Launcher.rowFont; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
    }

    Row {
        id: apps
        visible: home.parts.frequent.length > 0
        width: parent.width
        spacing: Theme.spaceXs
        Repeater {
            model: Launcher.live ? home.parts.frequent : []
            LauncherHomeCard {
                required property var modelData
                required property int index
                width: (apps.width - (home.parts.frequent.length - 1) * apps.spacing) / home.parts.frequent.length
                item: modelData; at: index
            }
        }
    }

    Row {
        visible: home.parts.recent.length + home.parts.quick.length > 0
        width: parent.width
        spacing: Theme.spaceS
        Column {
            visible: home.parts.recent.length > 0
            width: home.half
            Heading { text: "Recent" }
            Repeater {
                model: Launcher.live ? home.parts.recent : []
                LauncherHomeRow { width: parent.width; required property var modelData; required property int index; item: modelData; at: Launcher.homeOffset("recent") + index }
            }
        }
        Column {
            visible: home.parts.quick.length > 0
            width: home.half
            Heading { text: "Quick actions" }
            Grid {
                id: quick
                width: parent.width
                columns: Launcher.quickCols
                columnSpacing: Theme.spaceS
                Repeater {
                    model: Launcher.live ? home.parts.quick : []
                    LauncherHomeRow {
                        required property var modelData
                        required property int index
                        width: (quick.width - (quick.columns - 1) * quick.spacing) / quick.columns
                        item: modelData; at: Launcher.homeOffset("quick") + index
                    }
                }
            }
        }
    }
}
