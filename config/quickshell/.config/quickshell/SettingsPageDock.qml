import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

// Dock: on or off, where it sits and on which monitors, how it behaves, and its pinned apps
// (dock.pinned, app ids) and widgets (dock.widgets). Its look comes from the theme; every option works in
// every theme. It sits at the bottom, left or right of the screen, beside the island.
ColumnLayout {
    id: page
    spacing: 20

    property string query: ""
    readonly property var pinned: Config.dock.pinned
    readonly property var widgets: Config.dock.widgets.filter(id => Theme.dockWidgets[id] !== undefined)
    // everything on the dock in its order (DockOrder.arrange): a move saves dock.order, and pinned and widgets in
    // the same order, so the dock's own drag agrees with it
    readonly property var order: DockOrder.arrange(Config.dock.order, Config.dock.launcher, pinned, widgets)
    function saveOrder(list) {
        Config.set("dock", "order", list)
        Config.set("dock", "pinned", list.filter(k => k.startsWith("app:")).map(k => k.slice(4)))
        Config.set("dock", "widgets", list.filter(k => k.startsWith("widget:")).map(k => k.slice(7)))
    }
    function nudge(key, by) {
        const list = Array.from(order), i = list.indexOf(key), j = i + by
        if (i < 0 || j < 0 || j >= list.length) return
        list.splice(i, 1); list.splice(j, 0, key)
        saveOrder(list)
    }
    function placeKey(key, target, after) {
        if (key === target) return
        const list = order.filter(k => k !== key)
        list.splice(list.indexOf(target) + (after ? 1 : 0), 0, key)
        saveOrder(list)
    }
    function removeKey(key) {
        if (key === "launcher") Config.set("dock", "launcher", false)
        else if (key.startsWith("app:")) remove(key.slice(4))
        else if (key.startsWith("widget:")) showWidget(key.slice(7), false)
    }
    function nameOf(key) {
        return key === "launcher" ? "Launcher button" : key === "running" ? "Open apps"
             : key.startsWith("widget:") ? Theme.dockWidgets[key.slice(7)]?.name ?? key.slice(7)
             : DesktopEntries.byId(key.slice(4))?.name ?? key.slice(4) + " (not installed)"
    }
    // the widget whose options the sheet edits; a change saves at once and Cancel puts the old ones back
    property string editingWidget: ""
    function editWidget(id) { editingWidget = id; widgetSheet.show() }
    function setOption(id, k, v) {
        const all = JSON.parse(JSON.stringify(Config.dock.widgetOptions ?? {})), o = all[id] ?? {}
        o[k] = v; all[id] = o
        Config.set("dock", "widgetOptions", all)
    }
    function showWidget(id, on) { Config.set("dock", "widgets", on ? widgets.concat([id]) : widgets.filter(x => x !== id)) }
    readonly property var matches: {
        const q = query.trim().toLowerCase()
        if (!q) return []
        return DesktopEntries.applications.values
            .filter(e => !e.noDisplay && !pinned.includes(e.id) && (e.name.toLowerCase().includes(q) || e.id.toLowerCase().includes(q)))
            .sort((a, b) => a.name.localeCompare(b.name))
            .slice(0, 8)
    }
    function add(id) { Config.set("dock", "pinned", pinned.concat([id])); query = ""; search.text = ""; barSearch.text = "" }
    function remove(id) { Config.set("dock", "pinned", pinned.filter(x => x !== id)) }
    // dragging: `id` before or after `target` (the dock itself reorders the same way)
    function place(id, target, after) {
        if (id === target) return
        const list = pinned.filter(x => x !== id), i = list.indexOf(target)
        if (i < 0) return
        list.splice(i + (after ? 1 : 0), 0, id)
        Config.set("dock", "pinned", list)
    }




    SettingGroup {
        title: "Place"
        DesktopPreview { show: "dock"; Layout.fillWidth: true; Layout.topMargin: 4 }
        SettingRow {
            label: "Show the dock"
            ConfigToggle { section: "dock"; key: "enabled" }
        }
        SettingRow {
            visible: Config.dock.enabled
            label: "Position"
            hint: "At the " + Theme.dockEdge + " of the screen"
            Choice {
                readonly property var values: ["bottom", "left", "right"]
                options: ["Bottom", "Left", "Right"]
                index: Math.max(0, values.indexOf(Theme.dockMode))
                onPicked: i => Theme.setLayout({ dock: values[i] })
            }
        }
        SettingRow {
            saves: ["dock.iconSize"]
            // the named sizes over a slider for any size between: a size of your own lights no preset
            visible: Config.dock.enabled
            label: "Size"
            hint: Config.dock.iconSize + " px icons" + (dockSize.values.includes(Config.dock.iconSize) ? "" : ", your own size")
            PresetSlider {
                id: dockSize
                values: [36, 44, 52, 60]
                options: ["Small", "Medium", "Large", "Huge"]
                from: 24; to: 72
                value: Config.dock.iconSize
                unit: "px"
                accessibleName: "Dock size"
                onPicked: v => Config.set("dock", "iconSize", Math.round(v))
            }
        }
        SettingRow {
            visible: Config.dock.enabled
            label: "Spacing"
            hint: "Room around the icons"
            ConfigChoice { section: "dock"; key: "size"; values: ["compact", "regular", "roomy"]; labels: ["Compact", "Regular", "Roomy"] }
        }
        Repeater {
            model: Config.dock.enabled ? Quickshell.screens.filter(s => Machine.realScreen(s.name)) : []
            SettingRow {
                saves: ["dock.hiddenOn"]
                required property var modelData
                label: "On " + modelData.name
                hint: modelData.width + " × " + modelData.height
                Toggle {
                    checked: !Config.dock.hiddenOn.some(k => Displays.matches(k, modelData))
                    onToggled: on => Config.set("dock", "hiddenOn", on ? Config.dock.hiddenOn.filter(k => !Displays.matches(k, modelData))
                                                                        : Array.from(Config.dock.hiddenOn).concat([Displays.keyForName(modelData.name)]))
                }
            }
        }
        SettingRow {
            visible: Config.dock.enabled && Config.dock.showRunning && !Config.dock.combine
            label: "Open windows as names"
            hint: "Each open window shows just its app's name, without an icon, picture or title"
            ConfigToggle { section: "dock"; key: "nameOnly" }
        }
    }

    SettingGroup {
        visible: Config.dock.enabled
        title: "Look"
        GridLayout {   // each one drawn with your wallpaper and apps
            Layout.fillWidth: true
            Layout.margins: Theme.spaceM
            columns: width >= 560 ? 5 : 3
            columnSpacing: Theme.spaceM; rowSpacing: Theme.spaceM
            Repeater {
                model: [{ id: "theme", name: "Attached", hint: "Grows out of the screen's edge" },
                        { id: "solid", name: "Floating", hint: "A solid panel, off the edge" },
                        { id: "frosted", name: "Frosted glass", hint: "Blurs what's behind it" },
                        { id: "clear", name: "See-through", hint: "Tinted, without the blur" },
                        { id: "none", name: "Icons only", hint: "No background" }]
                DesignCard {
                    id: lookCard
                    chosen: Config.dock.look === modelData.id
                    onPicked: Config.set("dock", "look", modelData.id)
                    DockPicture { anchors.fill: parent; look: lookCard.modelData.id }
                }
            }
        }
        SettingRow {
            visible: Config.dock.look === "clear" || Config.dock.look === "frosted"
            label: "Tint"
            hint: Config.dock.tint > 0 ? "How strongly the dock's own colour covers what's behind it"
                : Config.dock.look === "frosted" ? "None: only the blur" : "None: the same as Icons only"
            ConfigSlider { section: "dock"; key: "tint"; from: 0; to: 100; step: 5; format: v => v + "%" }
        }
        SettingRow {
            label: "Open app mark"
            hint: "By each open app's icon; bigger on the one you're using"
            ThemeChoice { key: "dockMark"; own: Theme.dockStyle.mark ?? "dot"; values: ["dot", "line", "bar", "ring", "diamond"]; labels: ["Dot", "Line", "Bar", "Ring", "Diamond"] }
        }
        SettingRow {
            label: "Mark position"
            hint: ({ edge: "Between the icon and the screen's edge", inner: "On the side away from the screen's edge", left: Theme.dockVertical ? "Above the icon" : "Left of the icon" })[Theme.dockStyle.markSide ?? "edge"]
            ThemeChoice { key: "dockMarkSide"; own: Theme.dockStyle.markSide ?? "edge"; values: ["edge", "inner", "left"]; labels: ["Screen edge", "Inner side", "Beside"] }
        }
    }

    SettingGroup {
        visible: Config.dock.enabled
        title: "Behaviour"
        SettingRow {
            label: "Hide automatically"
            hint: "Slides away until the pointer touches its edge; stays on an empty desktop"
            ConfigToggle { section: "dock"; key: "autoHide" }
        }
        SettingRow {
            label: "Combine open apps with their icons"
            hint: Config.dock.combine ? "Like Windows' combined taskbar: an open app shares its icon; hover it for its windows"
                                      : "Off: pinned apps are launchers, every open window is its own tile after them"
            ConfigToggle { section: "dock"; key: "combine" }
        }
        SettingRow {
            visible: Config.dock.combine
            label: "Window previews on hover"
            hint: "A live picture of each window; click one to bring it up, middle-click to close it"
            ConfigToggle { section: "dock"; key: "previews" }
        }
        SettingRow {
            label: "Launcher button"
            hint: "The button at the dock's start that opens Search & Launcher. Off: Super or Super+Space still open it"
            ConfigToggle { section: "dock"; key: "launcher" }
        }
        SettingRow {
            saves: ["dock.launcherIcon"]
            visible: Config.dock.launcher
            label: "Launcher icon"
            hint: "Point at one to see how it moves; it plays on the dock when you point at the button or the launcher is open"
            Flow {   // section "dock", key "launcherIcon": each design drawn live; hover plays it
                spacing: 8
                Repeater {
                    model: iconSample.styles
                    Rectangle {
                        id: pick
                        required property var modelData
                        readonly property bool chosen: Config.dock.launcherIcon === modelData[0]
                        function choose() { Config.set("dock", "launcherIcon", modelData[0]) }
                        width: 64; height: 70
                        radius: Theme.radius
                        color: chosen ? Theme.accentWash : pickArea.containsMouse ? Qt.alpha(Theme.text, 0.06) : "transparent"
                        border { color: chosen ? Theme.accent : Qt.alpha(Theme.text, 0.15); width: chosen ? 2 : 1 }
                        activeFocusOnTab: true
                        Keys.onPressed: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { pick.choose(); e.accepted = true } }
                        FocusRing {}
                        Rectangle {   // the dock's tile behind it
                            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 7 }
                            width: 40; height: 40; radius: Math.round(40 * 0.27)
                            color: Qt.alpha(Theme.text, pickArea.containsMouse ? 0.17 : 0.07)
                            DockLauncherIcon {
                                anchors.centerIn: parent
                                style: pick.modelData[0]
                                size: 40
                                lit: pickArea.containsMouse || pick.activeFocus
                            }
                        }
                        Text {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
                            text: pick.modelData[1]
                            color: pick.chosen ? Theme.text : Theme.subtext
                            font { family: Theme.font; pixelSize: Theme.fontCaption }
                        }
                        MouseArea {
                            id: pickArea
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: "Launcher icon " + pick.modelData[1]
                            Accessible.checkable: true
                            Accessible.checked: pick.chosen
                            Accessible.onPressAction: pick.choose()
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pick.choose()
                        }
                    }
                }
                DockLauncherIcon { id: iconSample; visible: false }   // only for its list of designs
            }
        }
        SettingRow {
            label: "Show open apps"
            hint: Config.dock.combine ? "Open apps that aren't pinned join after the pinned ones" : "Each window as its own tile, after the pinned apps"
            ConfigToggle { section: "dock"; key: "showRunning" }
        }
        SettingRow {
            visible: Config.dock.showRunning && !Config.dock.combine && !Config.dock.nameOnly
            label: "Window pictures"
            hint: "A picture of each window, live while the pointer is on the dock. Off: just the app icon"
            ConfigToggle { section: "dock"; key: "thumbnails" }
        }
        SettingRow {
            saves: ["dock.thumbRefresh"]
            id: refreshRow
            readonly property var presets: [30, 60, 300, 900]
            property bool custom: !presets.includes(Config.dock.thumbRefresh)
            property string error: ""
            visible: Config.dock.showRunning && Config.dock.thumbnails && !Config.dock.combine && !Config.dock.nameOnly
            label: "Refresh pictures"
            hint: error !== "" ? error : "How often the pictures update while the pointer is elsewhere"
            Choice {
                options: ["30 s", "1 min", "5 min", "15 min", "Custom"]
                index: refreshRow.custom ? 4 : refreshRow.presets.indexOf(Config.dock.thumbRefresh)
                onPicked: i => {
                    refreshRow.custom = i === 4
                    if (i < 4) refreshRow.error = Config.set("dock", "thumbRefresh", refreshRow.presets[i])
                }
            }
        }
        SettingRow {
            saves: ["dock.thumbRefresh"]
            visible: refreshRow.visible && refreshRow.custom
            label: "Every (seconds)"
            hint: "10 to 86400, Enter to save"
            TextField {
                width: 96
                text: Config.dock.thumbRefresh
                onAccepted: refreshRow.error = Config.set("dock", "thumbRefresh", Math.round(Number(text)))
            }
        }
    }

    // every widget, drawn as it looks on the dock now; a click puts it on or takes it off
    SettingGroup {
        visible: Config.dock.enabled
        title: "Widgets"
        SettingRow { label: "Choose your widgets"; hint: "Click one to add it at the dock's end or take it off. Their order and options are below" }
        Flow {   // section "dock", key "widgets"
            id: gallery
            Layout.fillWidth: true; Layout.leftMargin: Theme.spaceM; Layout.rightMargin: Theme.spaceM; Layout.bottomMargin: Theme.spaceM
            readonly property int columns: Math.max(3, Math.floor(width / 112))
            Repeater {
                model: Object.keys(Theme.dockWidgets)
                Rectangle {
                    id: tile
                    required property string modelData
                    readonly property bool on: page.widgets.includes(modelData)
                    function flip() { page.showWidget(modelData, !on) }
                    width: Math.floor(gallery.width / gallery.columns); height: 96
                    radius: Theme.radius
                    color: tileArea.containsMouse ? Theme.fillHover : "transparent"
                    activeFocusOnTab: true
                    Keys.onReturnPressed: flip()
                    Keys.onSpacePressed: flip()
                    FocusRing {}
                    WidgetSample {
                        id: pic
                        modelData: tile.modelData
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.spaceM }
                        lit: tileArea.containsMouse || tile.activeFocus
                    }
                    Rectangle {   // on the dock
                        visible: tile.on
                        anchors { left: pic.right; top: pic.top; leftMargin: -12; topMargin: -6 }
                        width: 18; height: 18; radius: Theme.radius === 0 ? 0 : 9
                        color: Theme.accent
                        border { width: 2; color: Theme.surfaceColor }
                        Text { anchors.centerIn: parent; text: "\u{F012C}"; color: Theme.accentText; font { family: Theme.iconFont; pixelSize: Theme.fontCaption } }
                    }
                    Text {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: Theme.spaceS }
                        horizontalAlignment: Text.AlignHCenter
                        text: Theme.dockWidgets[tile.modelData].name
                        elide: Text.ElideRight
                        color: tile.on ? Theme.text : Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontCaption }
                    }
                    MouseArea {
                        id: tileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: tile.flip()
                        Accessible.role: Accessible.CheckBox
                        Accessible.name: Theme.dockWidgets[tile.modelData].name
                        Accessible.description: Theme.dockWidgets[tile.modelData].about
                        Accessible.checkable: true
                        Accessible.checked: tile.on
                        Accessible.onPressAction: tile.flip()
                    }
                }
            }
        }
    }

    // one list of everything on the dock, in its order: drag a row or use the arrows; add apps below
    SettingGroup {
        title: "Order · drag to arrange the whole dock"
        Repeater {
            model: page.order
            DragItem {
                id: it
                required property string modelData
                required property int index
                readonly property string kind: modelData === "launcher" || modelData === "running" ? modelData : modelData.split(":")[0]
                Layout.fillWidth: true
                implicitHeight: 48
                key: "dockorder"
                payload: modelData
                floatOn: page.parent
                radius: Theme.radius
                Rectangle { visible: it.index > 0 && !it.dragging; anchors { left: parent.left; right: parent.right; leftMargin: 16 } height: 1; color: Theme.stroke }
                Text {   // the grip
                    id: grip
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "\u{F01DD}"
                    color: it.hovered || it.dragging ? Theme.text : Theme.muted
                    font { family: Theme.iconFont; pixelSize: Theme.fontSize }
                }
                Item {   // what it is: the app's icon, the launcher's own design, or a glyph
                    id: mark
                    anchors { left: grip.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    width: 28; height: 28
                    IconImage {
                        visible: it.kind === "app"
                        anchors.centerIn: parent
                        implicitSize: 24
                        source: it.kind === "app" ? Quickshell.iconPath(DesktopEntries.byId(it.modelData.slice(4))?.icon ?? "", "application-x-executable") : ""
                    }
                    Loader {
                        active: it.kind === "widget"
                        sourceComponent: WidgetSample { modelData: it.modelData.slice(7); s: 28; lit: it.hovered }
                    }
                    Rectangle {
                        visible: it.kind === "launcher" || it.kind === "running"
                        anchors.fill: parent
                        radius: Math.round(width * 0.27)
                        color: Qt.alpha(Theme.text, 0.08)
                        DockLauncherIcon { visible: it.kind === "launcher"; anchors.centerIn: parent; size: 28; style: Config.dock.launcherIcon; lit: it.hovered }
                        Text {
                            visible: it.kind !== "launcher"
                            anchors.centerIn: parent
                            text: "\u{F05AF}"
                            color: Theme.text
                            font { family: Theme.iconFont; pixelSize: Theme.fontSize }
                        }
                    }
                }
                Column {
                    anchors { left: mark.right; leftMargin: 12; right: tools.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Text {
                        width: parent.width
                        text: page.nameOf(it.modelData)
                        elide: Text.ElideRight
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.fontSize }
                    }
                    Text {
                        width: parent.width
                        text: ({ launcher: "Opens Search & Launcher", app: "Pinned app", widget: Theme.dockWidgets[it.modelData.slice(7)]?.about ?? "Widget",
                                 running: Config.dock.showRunning ? (Config.dock.combine ? "Apps you have open that aren't pinned" : "Every open window") : "Off: turn on Show open apps above" })[it.kind]
                        elide: Text.ElideRight
                        color: Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontCaption }
                    }
                }
                Row {
                    id: tools
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    ArrowButton { anchors.verticalCenter: parent.verticalCenter; glyph: "\u{F0143}"; tip: "Move " + page.nameOf(it.modelData) + " earlier"; enabled: it.index > 0; onClicked: page.nudge(it.modelData, -1) }
                    ArrowButton { anchors.verticalCenter: parent.verticalCenter; glyph: "\u{F0140}"; tip: "Move " + page.nameOf(it.modelData) + " later"; enabled: it.index < page.order.length - 1; onClicked: page.nudge(it.modelData, 1) }
                    PillButton {
                        visible: it.kind === "widget" && (Theme.dockWidgets[it.modelData.slice(7)]?.options ?? []).length > 0
                        text: "Edit"
                        onClicked: page.editWidget(it.modelData.slice(7))
                    }
                    PillButton {   // kept in place on "Open apps" (nothing to remove) so the arrows line up
                        opacity: it.kind === "running" ? 0 : 1
                        enabled: it.kind !== "running"
                        text: it.kind === "app" ? "Unpin" : it.kind === "launcher" ? "Hide" : "Remove"
                        onClicked: page.removeKey(it.modelData)
                    }
                }
                DropSpot { anchors.fill: parent; key: "dockorder"; vertical: true; owner: it; onPlaced: (k, after) => page.placeKey(k, it.modelData, after) }
            }
        }
        SettingRow {
            label: "Add an app"
            hint: "Type part of the app's name; it joins after the last app"
            TextField {
                id: search
                width: 220
                placeholder: "e.g. Files"
                onTextChanged: page.query = text
                onAccepted: if (page.matches.length) page.add(page.matches[0].id)
            }
        }
        Repeater {
            model: page.matches
            AppRow {
                required property var modelData
                entry: modelData
                action: "Add"
                onTriggered: page.add(modelData.id)
            }
        }
        SettingRow {
            visible: !Config.dock.launcher
            label: "Launcher button"
            hint: "Opens Search & Launcher"
            PillButton { text: "Add"; onClicked: Config.set("dock", "launcher", true) }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "In the dock: drag an icon along it to reorder, right-click it to pin, unpin, minimise or quit."
        color: Theme.subtext
        wrapMode: Text.Wrap
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }

    ResetGroup { sections: ["dock"] }

    SettingsSheet {
        id: widgetSheet
        section: "dock"; key: "widgetOptions"
        title: Theme.dockWidgets[page.editingWidget]?.name ?? ""
        Loader {   // it follows the options as you pick them
            id: sheetPic
            property string of: page.editingWidget
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Theme.spaceS
            active: widgetSheet.shown && of !== ""
            sourceComponent: WidgetSample { modelData: sheetPic.of; s: 72 }
        }
        Text {
            Layout.fillWidth: true
            text: Theme.dockWidgets[page.editingWidget]?.about ?? ""
            wrapMode: Text.WordWrap
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
        Repeater {
            model: Theme.dockWidgets[page.editingWidget]?.options ?? []
            SettingRow {
                id: orow
                required property var modelData
                readonly property var now: Config.dock.widgetOptions?.[page.editingWidget]?.[modelData.key] ?? modelData.def ?? modelData.values?.[0]
                label: modelData.label
                hint: modelData.hint ?? ""
                Toggle {
                    visible: orow.modelData.toggle === true
                    checked: orow.now === true
                    onToggled: on => page.setOption(page.editingWidget, orow.modelData.key, on)
                }
                Choice {
                    visible: orow.modelData.toggle !== true
                    options: orow.modelData.labels ?? []
                    index: (orow.modelData.values ?? []).indexOf(orow.now)
                    onPicked: i => page.setOption(page.editingWidget, orow.modelData.key, orow.modelData.values[i])
                }
            }
        }
    }
}
