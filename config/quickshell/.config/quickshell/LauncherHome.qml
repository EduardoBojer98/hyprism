import QtQuick

// Launcher part: the suggestions before you type, as one list from top to bottom: your most used apps, then what you
// opened lately; each opens with Alt and its number. The quick actions are a row of buttons at the foot.
// Used by LauncherPanel.qml; reads the panel's state from the Launcher singleton. The arrows: HomeStep.js.
Column {
    id: home
    visible: Launcher.view === "home" && !Launcher.confirmFor
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceS; topMargin: 0 }
    readonly property var parts: Launcher.homeParts
    // where the item with this keyboard index sits, for keeping it in sight
    function place(i) {
        const a = parts.frequent.length, r = Launcher.homeOffset("quick")
        const it = i < a ? apps.itemAt(i) : i < r ? recent.itemAt(i - a) : quick.itemAt(i - r)
        return it ? it.mapToItem(home, 0, 0, it.width, it.height) : null
    }

    Repeater {
        id: apps
        model: Launcher.live ? home.parts.frequent : []
        LauncherHomeRow { required property var modelData; required property int index; width: home.width; item: modelData; at: index }
    }
    LauncherHomeLabel { visible: home.parts.recent.length > 0; text: "Recent"; leftPad: Theme.spaceM; topPad: home.parts.frequent.length ? Theme.spaceM : Theme.spaceXs; bottomPad: Theme.spaceXs }
    Repeater {
        id: recent
        model: Launcher.live ? home.parts.recent : []
        LauncherHomeRow { required property var modelData; required property int index; width: home.width; item: modelData; at: Launcher.homeOffset("recent") + index }
    }
    Item { visible: grid.visible && Launcher.homeOffset("quick") > 0; width: 1; height: Theme.spaceM }
    Grid {
        id: grid
        visible: home.parts.quick.length > 0
        width: parent.width
        columns: Launcher.quickCols
        spacing: Theme.spaceS
        Repeater {
            id: quick
            model: Launcher.live ? home.parts.quick : []
            LauncherHomeButton {
                required property var modelData
                required property int index
                width: (grid.width - (grid.columns - 1) * grid.spacing) / grid.columns
                item: modelData; at: Launcher.homeOffset("quick") + index
            }
        }
    }
}
