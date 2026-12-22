import QtQuick
import QtQuick.Layouts

// On-Screen Display: the pop-up that shows the volume, brightness and keyboard state as they change (Osd.qml, Config.osd).
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    SettingGroup {
        title: "Look and place"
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
    }

    SettingGroup {
        title: "Shows up for"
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

    ResetGroup { sections: ["osd"] }
}
