import QtQuick
import QtQuick.Layouts

// Mission Control: the overview of open windows with the workspaces along the top (Config.missionControl).
ColumnLayout {
    id: page
    spacing: 20

    // Mission Control as it opens with these options
    DeskPicture {
        id: scene
        readonly property real tile: width * ({ small: 0.09, medium: 0.12, large: 0.16 })[Config.missionControl.size]
        readonly property int spaces: Config.missionControl.screens === "this" ? 3 : 5
        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        Layout.maximumWidth: 640
        implicitHeight: width * 0.42
        shade: 0.6
        Accessible.role: Accessible.Graphic
        Accessible.name: "Preview of Mission Control"
        Row {
            id: strip
            anchors { top: parent.top; topMargin: parent.height * 0.06; horizontalCenter: parent.horizontalCenter }
            spacing: 8
            Repeater {
                model: scene.spaces + (Config.missionControl.newTile ? 1 : 0)
                Item {
                    required property int index
                    readonly property bool plus: Config.missionControl.newTile && index === 3
                    width: scene.tile + (index === 3 + (Config.missionControl.newTile ? 1 : 0) ? 14 : 0); height: scene.tile * 0.6   // room before the other screen's
                    Rectangle {
                        anchors.right: parent.right
                        width: scene.tile; height: parent.height
                        radius: Theme.radiusSmall / 2
                        color: Qt.alpha(Theme.surfaceColor, parent.plus ? 0.35 : 0.8)
                        border { width: parent.index === 0 ? 2 : 1; color: parent.index === 0 ? Theme.accent : Theme.strokeStrong }
                        Text { visible: parent.parent.plus; anchors.centerIn: parent; text: "+"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontSize } }
                    }
                }
            }
        }
        Row {
            anchors { top: strip.bottom; bottom: parent.bottom; margins: parent.height * 0.09; horizontalCenter: parent.horizontalCenter }
            spacing: 12
            Repeater {
                model: Config.missionControl.windows === "all" ? 4 : 2
                Rectangle {
                    required property int index
                    readonly property bool all: Config.missionControl.windows === "all"
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(parent.height * 1.5, scene.width * (all ? 0.2 : 0.36)); height: width / 1.5
                    radius: Theme.radiusSmall
                    color: Theme.surfaceColor
                    border { width: index === 0 ? 2 : 1; color: index === 0 ? Theme.accent : Theme.strokeStrong }
                    Column {
                        anchors { fill: parent; margins: 10 }
                        spacing: 5
                        Repeater { model: [0.5, 0.8, 0.65]; Rectangle { required property real modelData; width: parent.width * modelData; height: 3; radius: 1.5; color: Theme.muted; opacity: 0.6 } }
                    }
                }
            }
        }
    }

    SettingGroup {
        title: "Windows"
        SettingRow {
            label: "Opens on"
            hint: Config.missionControl.windows === "desktop" ? "This workspace's windows; the chip under them shows every window"
                                                             : "Every open window, this workspace's first, each marked with its workspace"
            ConfigChoice { section: "missionControl"; key: "windows"; values: ["all", "desktop"]; labels: ["All windows", "This workspace"] }
        }
    }

    SettingGroup {
        title: "Workspaces along the top"
        SettingRow {
            label: "Screens"
            hint: Config.missionControl.screens === "this" ? "Only the workspaces of the screen it opens on"
                                                           : "Every screen's workspaces, side by side, each under its screen's name"
            ConfigChoice { section: "missionControl"; key: "screens"; values: ["all", "this"]; labels: ["Every screen", "This screen"] }
        }
        SettingRow {
            label: "Click a workspace to"
            hint: Config.missionControl.click === "browse" ? "Show its windows; a second click, or a click on a window, goes there"
                                                          : "Go to it and close Mission Control"
            ConfigChoice { section: "missionControl"; key: "click"; values: ["switch", "browse"]; labels: ["Go there", "See its windows"] }
        }
        SettingRow {
            label: "New workspace tile"
            hint: "An empty workspace at the end of the row: click it to start one, or drop a window on it"
            ConfigToggle { section: "missionControl"; key: "newTile" }
        }
        SettingRow {
            label: "Picture size"
            hint: "Smaller when there are too many to fit"
            ConfigChoice { section: "missionControl"; key: "size"; values: ["small", "medium", "large"]; labels: ["Small", "Medium", "Large"] }
        }
    }

    SettingGroup {
        title: "Keys"
        GridLayout {
            Layout.fillWidth: true
            Layout.margins: 16
            columns: width > 520 ? 4 : 2
            columnSpacing: Theme.spaceM; rowSpacing: Theme.spaceS
            Repeater {
                model: ["Super+W", "Open and close", "Type", "Find a window", "Arrows", "Pick a window", "Enter", "Go to it",
                        "Delete", "Close it (or middle click)", "1–9", "Go to a workspace", "Ctrl+1–9", "Send the window there", "Escape", "Clear the search, then close"]
                Text {
                    required property string modelData
                    required property int index
                    readonly property bool key: index % 2 === 0
                    Layout.fillWidth: !key
                    text: modelData
                    wrapMode: Text.Wrap
                    color: key ? Theme.text : Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontLabel; weight: key ? Font.DemiBold : Font.Normal }
                }
            }
        }
        SettingRow {
            label: "Other ways in"
            hint: "A three-finger swipe up, or a corner of the screen (Hot Corners)"
            PillButton { text: "Open it now"; onClicked: MissionControl.toggle() }
        }
    }

    ResetGroup { sections: ["missionControl"] }
}
