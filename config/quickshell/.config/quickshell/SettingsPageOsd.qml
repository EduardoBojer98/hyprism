import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

// On-Screen Display: the pop-up that shows the volume, brightness and keyboard state as they change (Osd.qml, Config.osd).
// The picture and the designs all draw the sample picked under the picture.
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    readonly property var designs: [
        { id: "bar",    name: "Bar",    hint: "A slim level beside its icon" },
        { id: "tile",   name: "Tile",   hint: "A square with a large icon and ten cells" },
        { id: "fill",   name: "Fill",   hint: "The whole card fills with your accent" },
        { id: "column", name: "Column", hint: "An upright level, made for a side of the screen" },
    ]
    readonly property var samples: [
        { name: "Volume",     icon: "\u{F057E}", level: 0.6, label: "", lock: null },
        { name: "Brightness", icon: "\u{F00DF}", level: 0.85, label: "", lock: null },
        { name: "Microphone", icon: "\u{F036D}", level: 0, label: "Mic muted", lock: null },
        { name: "Layout",     icon: "\u{F030C}", level: 0, label: Keyboard.short || "US", lock: null },
        { name: "Caps Lock",  icon: "\u{F0632}", level: 0, label: "Caps Lock on", lock: { kind: "caps", on: true } },
    ]
    property int picked: 0
    readonly property var sample: samples[picked]

    SettingGroup {
        DesktopPreview { show: "osd"; osd: page.sample; Layout.fillWidth: true; Layout.topMargin: 4 }
        SettingRow {
            label: "Try it with"
            hint: "Show puts the real one on your screen"
            Choice { options: page.samples.map(s => s.name); index: page.picked; onPicked: i => page.picked = i }
            PillButton { text: "Show"; primary: true; onClicked: SettingsApp.osdDemo(page.sample) }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: width >= 560 ? 4 : 2
        columnSpacing: Theme.spaceM
        rowSpacing: Theme.spaceL
        Repeater {
            model: page.designs
            DesignCard {
                id: design
                chosen: Config.osd.style === modelData.id
                onPicked: Config.set("osd", "style", modelData.id)
                ClippingRectangle {
                    anchors.fill: parent
                    radius: Theme.radiusSmall
                    color: Theme.base
                    Image {
                        anchors.fill: parent
                        source: Wallpapers.current ? "file://" + Wallpapers.still(Wallpapers.current) : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 1280   // one size, so the previews share one decoded picture
                        asynchronous: true
                    }
                    OsdCard {
                        anchors.centerIn: parent
                        width: implicitWidth; height: implicitHeight
                        scale: Math.min(1, (parent.width - 2 * Theme.spaceM) / width, (parent.height - 2 * Theme.spaceS) / height)
                        look: design.modelData.id
                        icon: page.sample.icon
                        level: page.sample.level
                        label: page.sample.label
                        lock: page.sample.lock
                    }
                }
            }
        }
    }

    SettingGroup {
        title: "Size and place"
        SettingRow {
            label: "Size"
            ConfigChoice { section: "osd"; key: "size"; values: ["compact", "regular", "large"]; labels: ["Compact", "Regular", "Large"] }
        }
        SettingRow {
            label: "Position"
            ConfigChoice { section: "osd"; key: "position"; values: ["bottom", "top", "left", "right", "center"]; labels: ["Bottom", "Top", "Left", "Right", "Centre"] }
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
    }

    SettingGroup {
        title: "Shows up for"
        SettingRow { label: "Volume"; hint: "When the volume changes, or the sound is muted"; ConfigToggle { section: "osd"; key: "volume" } }
        SettingRow { label: "Brightness"; hint: "When the brightness keys change the screen"; ConfigToggle { section: "osd"; key: "brightness" } }
        SettingRow { label: "Microphone mute"; hint: "When the microphone is muted or back on"; ConfigToggle { section: "osd"; key: "micMute" } }
        SettingRow { label: "Keyboard layout"; hint: "When you switch to another layout"; ConfigToggle { section: "osd"; key: "layout" } }
        SettingRow {
            label: "Caps Lock and Num Lock"
            hint: "When either turns on or off"
            ConfigToggle { section: "osd"; key: "capsLock" }
        }
        SettingRow { label: "Touchpad and power mode"; hint: "When a key turns the touchpad off, or the power mode changes"; ConfigToggle { section: "osd"; key: "modes" } }
    }

    ResetGroup { sections: ["osd"] }
}
