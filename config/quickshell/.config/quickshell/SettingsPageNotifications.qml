import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

// Notifications: your screen with the real cards on it (click a spot to move them; it replays their entrance as you
// change things), the three designs as pictures of themselves, their size and motion, a row per priority (time, sound,
// a test through the shell's own server), Do Not Disturb with a daily schedule, apps kept quiet, the notification
// centre, and the on-screen display.
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    readonly property var c: Config.notifications
    readonly property var soundIds: [""].concat(Object.keys(Notifications.sounds))
    // apps that have sent something (still in the history), plus any muted earlier
    readonly property var apps: [...new Set(Notifications.history.map(n => n.appName || "Other").concat(c.mutedApps))].sort((a, b) => a.localeCompare(b))
    // what the samples show: plain records, like notifications kept from an earlier session
    readonly property var sample: ({ id: "sample", appName: "Mail", appIcon: "internet-mail", image: "", desktopEntry: "",
                                     summary: "Lunch at one?", body: "Booked a table by the window. Bring the slides if you can.",
                                     urgency: 1, actions: [], hints: ({}) })
    readonly property var sampleWithButtons: Object.assign({}, sample, { id: "sample-buttons",
        actions: [{ identifier: "reply", text: "Reply", invoke: () => {} }, { identifier: "later", text: "Later", invoke: () => {} }] })
    readonly property var sampleDownload: ({ id: "sample-download", appName: "Files", appIcon: "folder-download", image: "", desktopEntry: "",
                                             summary: "Copying holiday.zip", body: "1.2 GB of 1.9 GB", urgency: 1, actions: [], hints: ({ value: 64 }) })
    readonly property var sampleCall: ({ id: "sample-call", appName: "Calendar", appIcon: "office-calendar", image: "", desktopEntry: "",
                                         summary: "Stand-up", body: "In 5 minutes", urgency: 1, actions: [], hints: ({}) })
    readonly property var designs: [
        { id: "tile",    name: "Tile",    hint: "A picture beside the text, buttons across the foot" },
        { id: "capsule", name: "Capsule", hint: "One line; opens under the pointer" },
        { id: "feed",    name: "Feed",    hint: "One joined list, read by time" },
    ]
    readonly property var places: [["top-left", "Top left"], ["top", "Top"], ["top-right", "Top right"],
                                   ["bottom-left", "Bottom left"], ["bottom", "Bottom"], ["bottom-right", "Bottom right"]]
    readonly property string placeNow: Notifications.corner

    // one priority: how long its popups stay, its sound (picking one plays it) and a real one to try
    component Priority: SettingRow {
        id: pr
        property string kind        // low | normal | critical, for the test
        property string timeKey
        property string soundKey
        property var times
        Row {
            spacing: Theme.spaceS
            Dropdown {
                width: 124
                accessibleName: pr.label + " popups stay"
                readonly property var labels: pr.times.map(t => t ? t + " s" : "Until closed")
                options: labels
                current: page.c[pr.timeKey] ? page.c[pr.timeKey] + " s" : "Until closed"
                onPicked: v => Config.set("notifications", pr.timeKey, pr.times[labels.indexOf(v)])
            }
            Dropdown {
                width: 124
                accessibleName: pr.label + " sound"
                options: page.soundIds.map(id => id ? Notifications.sounds[id] : "No sound")
                current: page.c[pr.soundKey] ? (Notifications.sounds[page.c[pr.soundKey]] ?? page.c[pr.soundKey]) : "No sound"
                onPicked: v => {
                    const id = page.soundIds[options.indexOf(v)]
                    Config.set("notifications", pr.soundKey, id)
                    Notifications.lastSound = 0
                    Notifications.playSound(id)
                }
            }
            PillButton { text: "Try"; Accessible.name: "Try a " + pr.label.toLowerCase() + " notification"; onClicked: Notifications.test(pr.kind) }
        }
    }
    component Paper: Image {   // the desktop behind the cards
        anchors.fill: parent
        source: Wallpapers.current ? "file://" + Wallpapers.still(Wallpapers.current) : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1280   // one size, so the previews share one decoded picture
        asynchronous: true
    }

    // ---- preview: your screen, with the real cards where they'd be ---------------------------------------
    ClippingRectangle {
        id: stage
        Layout.fillWidth: true
        implicitHeight: Math.max(Math.round(width * 0.5), stack.height * stack.scale + 2 * Theme.spaceXl)
        radius: Theme.radiusLarge
        color: Theme.base
        // the entrance, replayed when the look changes: t goes 0 -> 1 the way Notifications.effect brings a popup in
        property real t: 1
        readonly property string fx: Notifications.effect
        readonly property real side: page.placeNow.endsWith("left") ? -1 : 1
        function replay() { if (fx !== "none") { replayAnim.restart() } }
        NumberAnimation { id: replayAnim; target: stage; property: "t"; from: 0; to: 1; duration: Math.max(Theme.enter, Theme.anim)
                          easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve }
        Connections {
            target: Notifications
            function onEffectChanged() { stage.replay() }
            function onDensityChanged() { stage.replay() }
            function onCornerChanged() { stage.replay() }
        }
        Paper {}
        Repeater {   // the six places: click one to move them there
            model: page.places
            Rectangle {
                id: spot
                required property var modelData
                readonly property string where: modelData[0]
                readonly property bool chosen: page.placeNow === where
                function pick() { Config.set("notifications", "position", where) }
                width: stage.width / 3 - Theme.spaceM; height: stage.height / 2 - Theme.spaceM
                x: where.endsWith("left") ? Theme.spaceS : where.endsWith("right") ? stage.width - width - Theme.spaceS : (stage.width - width) / 2
                y: where.startsWith("top") ? Theme.spaceS : stage.height - height - Theme.spaceS
                radius: Theme.radius
                color: !chosen && spotArea.containsMouse ? Qt.alpha(Theme.surfaceColor, 0.7) : "transparent"
                activeFocusOnTab: true
                Keys.onReturnPressed: pick()
                Keys.onSpacePressed: pick()
                FocusRing {}
                Accessible.role: Accessible.RadioButton
                Accessible.name: "Popups at the " + modelData[1].toLowerCase()
                Accessible.checked: chosen
                Accessible.onPressAction: pick()
                Text {
                    visible: !spot.chosen && (spotArea.containsMouse || spot.activeFocus)
                    anchors.centerIn: parent
                    text: "Move here"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
                }
                MouseArea { id: spotArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: spot.pick() }
            }
        }
        Column {
            id: stack
            readonly property bool low: page.placeNow.startsWith("bottom")
            readonly property bool atLeft: page.placeNow.endsWith("left")
            readonly property bool atRight: page.placeNow.endsWith("right")
            scale: Math.min(1, (stage.width - Theme.spaceL * 2) / width)
            transformOrigin: atLeft ? (low ? Item.BottomLeft : Item.TopLeft) : atRight ? (low ? Item.BottomRight : Item.TopRight) : low ? Item.Bottom : Item.Top
            width: Notifications.cardWidth
            x: atLeft ? Theme.spaceL : atRight ? stage.width - width - Theme.spaceL : (stage.width - width) / 2
            y: low ? stage.height - height - Theme.spaceXl : Theme.spaceL
            spacing: Notifications.between
            Repeater {
                id: samples
                model: [page.sampleWithButtons, page.sampleDownload]
                NotificationCard {
                    id: shot
                    required property var modelData
                    required property int index
                    width: stack.width
                    banner: true
                    first: index === 0
                    last: index === samples.count - 1
                    forceOpen: index === 0
                    enabled: false
                    notification: modelData
                    stacked: index === 1 && page.c.groupByApp ? 2 : 0   // grouped: the second app's folded stack
                    opacity: stage.fx === "none" ? 1 : stage.t
                    transform: Translate {
                        x: stage.fx === "slide" && Theme.moves ? stage.side * (1 - stage.t) * stack.width : 0
                        y: stage.fx === "drop" ? (stack.low ? 1 : -1) * (1 - stage.t) * Theme.travel : 0
                    }
                    scale: stage.fx === "scale" && Theme.moves ? 0.85 + 0.15 * stage.t : 1
                }
            }
        }
        Rectangle { anchors.fill: parent; radius: Theme.radiusLarge; color: "transparent"; border { color: Theme.stroke; width: 1 } }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceL
        Repeater {
            model: page.designs
            DesignCard {
                id: design
                chosen: page.c.style === modelData.id
                onPicked: { Config.set("notifications", "style", modelData.id); stage.replay() }
                ClippingRectangle {
                    anchors.fill: parent
                    radius: Theme.radiusSmall
                    color: Theme.base
                    Paper {}
                    Column {
                        anchors.centerIn: parent
                        width: 340
                        scale: (parent.width - 2 * Theme.spaceM) / width
                        spacing: design.modelData.id === "feed" ? -1 : Theme.spaceS
                        Repeater {
                            id: minis
                            model: design.modelData.id === "tile" ? [page.sampleWithButtons] : design.modelData.id === "feed" ? [page.sample, page.sampleDownload] : [page.sample, page.sampleDownload, page.sampleCall]
                            NotificationCard {
                                required property var modelData
                                required property int index
                                width: parent.width
                                look: design.modelData.id
                                banner: true
                                first: index === 0
                                last: index === minis.count - 1
                                enabled: false
                                notification: modelData
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- look -------------------------------------------------------------------------------------------
    SettingGroup {
        title: "Size and motion"
        SettingRow {
            label: "Density"
            hint: ({ compact: "Tight padding, small icons, two lines of text", regular: "More room, three lines of text",
                     roomy: "Big icons and type, four lines of text" })[page.c.density] ?? ""
            ConfigChoice { section: "notifications"; key: "density"; values: ["compact", "regular", "roomy"]; labels: ["Compact", "Regular", "Roomy"] }
        }
        SettingRow {
            label: "Width"
            hint: "Popups and the notification centre"
            ConfigSlider { section: "notifications"; key: "width"; from: 280; to: 560; step: 20; format: v => v + " px" }
        }
        SettingRow {
            label: "Text size"
            hint: "Text and icons, on top of the density"
            ConfigSlider { section: "notifications"; key: "size"; from: 80; to: 150; step: 10; format: v => v + "%" }
        }
        SettingRow {
            label: "Coming and going"
            hint: Theme.moves ? "" : "Animations are reduced (Settings > Appearance): only the fade shows"
            ConfigChoice { section: "notifications"; key: "effect"; own: Notifications.effect; values: ["drop", "slide", "fade", "scale", "none"]; labels: ["Drop", "Slide", "Fade", "Scale", "None"] }
        }
        SettingRow {
            label: "App icons and pictures"
            hint: "Off: text only, in popups and the notification centre"
            ConfigToggle { section: "notifications"; key: "showIcons" }
        }
        SettingRow {
            label: "App buttons"
            hint: "Reply, Mark as read and the like. Off: click the notification to open it"
            ConfigToggle { section: "notifications"; key: "showActions" }
        }
        SettingRow {
            label: "Group by app"
            hint: "One popup per app with a count of the rest, and the notification centre folded by app"
            ConfigToggle { section: "notifications"; key: "groupByApp" }
        }
        SettingRow {
            label: "Popups on screen at once"
            hint: "More wait their turn; all of them are in the notification centre"
            ConfigSlider { section: "notifications"; key: "maxVisible"; from: 1; to: 8; step: 1; format: v => String(v) }
        }
    }

    // ---- priorities ---------------------------------------------------------------------------------------
    SettingGroup {
        title: "Time on screen and sound"
        Priority { label: "Low"; hint: "Background news"; kind: "low"; timeKey: "timeoutLowSec"; soundKey: "soundLow"; times: [2, 4, 6, 10] }
        Priority { label: "Normal"; hint: Notifications.dnd ? "Held now: Do Not Disturb is on" : "An app can ask for its own time"; kind: "normal"; timeKey: "timeoutSec"; soundKey: "sound"; times: [4, 6, 10, 15] }
        Priority { label: "Critical"; hint: "Low battery, failed backups. Shows and sounds during Do Not Disturb too"; kind: "critical"; timeKey: "timeoutCriticalSec"; soundKey: "soundCritical"; times: [0, 10, 30, 60] }
        SettingRow {
            label: "Volume"
            hint: "Relative to the system volume"
            ConfigSlider { section: "notifications"; key: "volume"; from: 0; to: 100; step: 5; format: v => v + "%" }
        }
    }

    // ---- quiet ------------------------------------------------------------------------------------
    SettingGroup {
        title: "Do Not Disturb"
        SettingRow {
            label: "Do Not Disturb"
            hint: Notifications.scheduled ? "On by the schedule until " + page.c.dndTo + ". Focus in the Control Center ends it early."
                                          : "No popups or sound except critical ones; everything still lands in the notification centre"
            ConfigToggle { section: "notifications"; key: "dnd" }
        }
        SettingRow {
            label: "Every day on a schedule"
            ConfigToggle { section: "notifications"; key: "dndSchedule" }
        }
        SettingRow {
            visible: page.c.dndSchedule
            label: "From – to"
            hint: "24-hour time, e.g. 22:00 – 07:00"
            RowLayout {
                spacing: Theme.spaceS
                Repeater {
                    model: ["dndFrom", "dndTo"]
                    TextField {
                        required property string modelData
                        Layout.preferredWidth: 72
                        accessibleName: modelData === "dndFrom" ? "Do Not Disturb from" : "Do Not Disturb until"
                        text: page.c[modelData]
                        invalid: !/^([01]?\d|2[0-3]):[0-5]\d$/.test(text)
                        onAccepted: if (!invalid) Config.set("notifications", modelData, text.length === 4 ? "0" + text : text)
                        // typing breaks the text binding: show the saved value again after any change
                        Connections {
                            target: Config
                            function onNotificationsChanged() { parent.text = page.c[parent.modelData] }
                        }
                    }
                }
            }
        }
    }

    SettingGroup {
        title: "Apps"
        Text {
            visible: page.apps.length === 0
            Layout.fillWidth: true
            Layout.margins: 16
            text: "Apps show up here once they've sent a notification."
            color: Theme.muted
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        Repeater {
            model: page.apps
            SettingRow {
                id: appRow
                required property string modelData
                readonly property bool muted: page.c.mutedApps.includes(modelData)
                label: modelData
                hint: muted ? "Only in the notification centre: no popup or sound" : "Popups and sound"
                Toggle {
                    checked: !appRow.muted
                    onToggled: on => Config.set("notifications", "mutedApps",
                        on ? page.c.mutedApps.filter(a => a !== modelData) : page.c.mutedApps.concat([modelData]))
                }
            }
        }
    }

    SettingGroup {
        title: "Notification centre"
        SettingRow {
            label: "Keep in history"
            ConfigChoice { section: "notifications"; key: "historyMax"; values: [50, 100, 300]; labels: ["50", "100", "300"] }
        }
        SettingRow {
            label: "Clear history"
            hint: Notifications.history.length + " notifications"
            PillButton { text: "Clear all"; enabled: Notifications.history.length > 0; onClicked: Notifications.clearAll() }
        }
        SettingRow {
            label: "Keep dismissed ones"
            hint: "Listed under Earlier in the notification centre, so you can find one you dismissed or missed"
            ConfigChoice { section: "notifications"; key: "keepDays"; values: [0, 1, 7, 30]; labels: ["Off", "1 day", "7 days", "30 days"] }
        }
        SettingRow {
            label: "Clear dismissed ones"
            hint: Notifications.earlier.length + " under Earlier"
            PillButton { text: "Clear history"; enabled: Notifications.earlier.length > 0; onClicked: Notifications.clearEarlier() }
        }
    }

    SettingGroup {
        title: "On-screen display"
        DesktopPreview { show: "osd"; Layout.fillWidth: true; Layout.topMargin: 4 }
        SettingRow {
            label: "Size"
            ConfigChoice { section: "osd"; key: "size"; values: ["compact", "regular", "large"]; labels: ["Compact", "Regular", "Large"] }
        }
        SettingRow {
            label: "Position"
            ConfigChoice { section: "osd"; key: "position"; values: ["bottom", "top", "center"]; labels: ["Bottom", "Top", "Centre"] }
        }
        SettingRow {
            label: "Screen"
            hint: Config.osd.screen === "cursor" ? "The screen with the pointer, where you're working" : "The main screen (Settings > Displays), else the one you're working on"
            ConfigChoice { section: "osd"; key: "screen"; values: ["main", "cursor"]; labels: ["Main display", "Pointer's display"] }
        }
        SettingRow {
            label: "Stays for"
            ConfigSlider { section: "osd"; key: "timeoutMs"; from: 600; to: 5000; step: 100; format: v => (v / 1000).toFixed(1) + " s" }
        }
        SettingRow {
            label: "Show a sample"
            hint: "The real one, on screen, with these settings"
            PillButton { text: "Show"; primary: true; onClicked: SettingsApp.osdDemo() }
        }
        SettingRow { label: "Volume"; hint: "A pop-up when the volume or mute changes"; ConfigToggle { section: "osd"; key: "volume" } }
        SettingRow { label: "Brightness"; ConfigToggle { section: "osd"; key: "brightness" } }
        SettingRow { label: "Microphone mute"; ConfigToggle { section: "osd"; key: "micMute" } }
        SettingRow { label: "Keyboard layout"; ConfigToggle { section: "osd"; key: "layout" } }
        SettingRow {
            label: "Caps Lock"
            hint: "Shown when you press Caps Lock, if the keyboard has a Caps Lock light"
            ConfigToggle { section: "osd"; key: "capsLock" }
        }
    }

    ResetGroup { sections: ["notifications", "osd"] }
}
