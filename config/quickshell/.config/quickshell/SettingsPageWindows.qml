import QtQuick
import QtQuick.Layouts

// Window Behaviour: how Hyprland lays out new windows, which window gets focus, and moving and
// resizing (Config.windows; ThemeSync applies it live and saves
// hypr/settings/windows.lua).
ColumnLayout {
    id: page
    spacing: 20

    readonly property string layout: Config.windows.layout

    SettingGroup {
        title: "Layout"
        RowLayout {   // each layout drawn with its own options, so a change below shows here
            Layout.fillWidth: true
            Layout.margins: Theme.spaceM
            spacing: Theme.spaceM
            Repeater {
                model: [{ id: "dwindle", name: "Split", hint: "Each new window splits the one you're in" },
                        { id: "master", name: "Main + stack", hint: "One main window, the others beside it" },
                        { id: "scrolling", name: "Scrolling", hint: "Columns side by side; scroll to the ones off screen" }]
                DesignCard {
                    id: card
                    chosen: page.layout === modelData.id
                    onPicked: Config.set("windows", "layout", modelData.id)
                    LayoutPicture { anchors.fill: parent; layout: card.modelData.id }
                }
            }
        }
        SettingRow {
            label: "Open new windows floating"
            hint: "Instead of tiling them; also in the Control Center and as a menu bar item"
            ConfigToggle { section: "windows"; key: "floatAll" }
        }
        SettingRow {
            visible: page.layout === "dwindle"
            label: "New windows open"
            ConfigChoice { section: "windows"; key: "newSplit"; values: [0, 1, 2]; labels: ["Toward the mouse", "Left or above", "Right or below"] }
        }
        SettingRow {
            visible: page.layout === "dwindle"
            label: "Split where the mouse is"
            hint: "Mouse in the top half of a window: the new one goes above it, and so on"
            ConfigToggle { section: "windows"; key: "smartSplit" }
        }
        SettingRow {
            visible: page.layout === "master"
            label: "A new window becomes"
            ConfigChoice { section: "windows"; key: "masterNew"; values: ["master", "slave"]; labels: ["The main one", "Part of the stack"] }
        }
        SettingRow {
            visible: page.layout === "master"
            label: "Main window sits"
            ConfigChoice { section: "windows"; key: "masterSide"; values: ["left", "right", "top", "center"]; labels: ["Left", "Right", "Top", "Centre"] }
        }
        SettingRow {
            visible: page.layout === "master"
            label: "Main window's size"
            hint: "Its share of the screen"
            ConfigSlider { section: "windows"; key: "masterSize"; from: 0.3; to: 0.8; step: 0.05; format: v => Math.round(v * 100) + "%" }
        }
        SettingRow {
            visible: page.layout === "scrolling"
            label: "Column width"
            hint: "Share of the screen each new column takes"
            ConfigSlider { section: "windows"; key: "columnWidth"; from: 0.3; to: 1; step: 0.05; format: v => Math.round(v * 100) + "%" }
        }
        SettingRow {
            label: "A window on its own"
            hint: ({ normal: "Fills the workspace, with the usual gaps", edge: "Fills it to the edges: no gaps, border or round corners",
                     narrow: "Stays in the middle, no wider than 4:3. For wide screens" })[Config.windows.alone]
            ConfigChoice { section: "windows"; key: "alone"; values: ["normal", "edge", "narrow"]; labels: ["Normal", "Edge to edge", "Narrow"] }
        }
    }

    SettingGroup {
        title: "Focus"
        SettingRow {
            label: "Focus follows the mouse"
            hint: "Off: click a window to use it"
            ConfigToggle { section: "windows"; key: "followMouse" }
        }
        SettingRow {
            label: "Let apps bring themselves forward"
            hint: "For example a link opening in the browser on another workspace takes you there"
            ConfigToggle { section: "windows"; key: "focusOnActivate" }
        }
        SettingRow {
            label: "New window while one is full screen"
            hint: ["It waits behind the full-screen window", "It opens full screen in its place", "Full screen ends and both show"][Config.windows.underFullscreen]
            ConfigChoice { section: "windows"; key: "underFullscreen"; values: [0, 1, 2]; labels: ["Wait behind", "Take over", "End full screen"] }
        }
        SettingRow {
            label: "Move the pointer to the focused window"
            hint: "When you switch windows from the keyboard"
            ConfigToggle { section: "windows"; key: "warpCursor" }
        }
    }

    SettingGroup {
        title: "Moving and resizing"
        SettingRow {
            label: "Resize by dragging a window's edge"
            hint: "Super + right-drag works anywhere in the window either way"
            ConfigToggle { section: "windows"; key: "resizeOnBorder" }
        }
        SettingRow {
            label: "Line up floating windows"
            hint: "Dragged close to a screen edge or another window, they stick to it"
            ConfigToggle { section: "windows"; key: "snap" }
        }
        SettingRow {
            visible: Config.windows.snap
            label: "How close"
            ConfigSlider { section: "windows"; key: "snapDistance"; from: 5; to: 60; step: 5; format: v => v + " px" }
        }
        SettingRow {
            label: "Tile by dropping on a screen edge"
            hint: "Left or right edge: it takes that half. Top edge: it is maximised"
            ConfigToggle { section: "windows"; key: "edgeSnap" }
        }
    }

    SettingGroup {
        title: "Pointer"
        SettingRow {
            label: "Hide it while typing"
            ConfigToggle { section: "windows"; key: "hideCursorTyping" }
        }
        SettingRow {
            label: "Hide it when it rests"
            hint: "Until you move it again"
            ConfigChoice { section: "windows"; key: "pointerIdle"; values: [0, 3, 10, 30]; labels: ["Never", "3 s", "10 s", "30 s"] }
        }
    }

    ResetGroup {
        sections: ["windows"]
        keys: ["layout", "newSplit", "smartSplit", "masterNew", "masterSide", "masterSize", "alone", "columnWidth", "followMouse", "focusOnActivate",
               "warpCursor", "underFullscreen", "pointerIdle", "resizeOnBorder", "snap", "snapDistance", "edgeSnap", "floatAll", "hideCursorTyping"]
    }
}
