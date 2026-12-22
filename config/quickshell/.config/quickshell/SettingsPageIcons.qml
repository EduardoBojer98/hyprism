import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Icons & Cursor. Icons: the icon theme for GTK apps and this session. The shell's own icons use Papirus-Dark
// (shell.qml pragma, applied at the next shell restart). Qt/KDE apps (Dolphin) follow KDE's
// icon setting, which this page never changes; it is already Papirus.
// Cursor: theme and size for Hyprland, GTK and new apps (ThemeSync applies it live with hyprctl setcursor + gsettings;
// hypr/modules/env.lua reads it at login). Apps that are already open keep their old cursor until they restart.
// "Add theme" installs a downloaded theme for you only (~/.local/bin/theme-add).
ColumnLayout {
    id: page
    spacing: 20
    property string status: ""
    property string cursorStatus: ""

    ThemeAdder {
        id: adder
        kind: "icons"
        onDone: (names, error) => {
            page.status = error || "Added " + names.join(", ")
            if (names.length) { Config.set("appearance", "iconTheme", names[0]); cards.reload() }
        }
    }

    SettingGroup {
        title: "Icon theme"
        Text {
            Layout.fillWidth: true
            Layout.margins: 16
            Layout.bottomMargin: 0
            text: "App icons in the dock, launcher and lists (Papirus and breeze switch to their light or dark set with the theme)"
            color: Theme.subtext
            wrapMode: Text.Wrap
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        ThemeCards { id: cards; kind: "icons"; key: "iconTheme"; own: Theme.current.icons || "Papirus" }
        SettingRow {
            label: "Add a theme"
            hint: page.status !== "" ? page.status : "A downloaded .tar.gz, .tar.xz or .zip (e.g. from store.kde.org or gnome-look.org), or an unpacked folder"
            PillButton { text: "From file…"; onClicked: adder.pickFile() }
            PillButton { text: "From folder…"; onClicked: adder.pickFolder() }
        }
    }
    SettingGroup {
        SettingRow {
            label: "Tray icons in the bar's colour"
            hint: "Matches the bar's own icons; off keeps each app's colours"
            ConfigToggle { section: "appearance"; key: "monoTray" }
        }
    }
    ThemeAdder {
        id: cursorAdder
        kind: "cursors"
        onDone: (names, error) => {
            page.cursorStatus = error || "Added " + names.join(", ")
            if (names.length) { Config.set("appearance", "cursorTheme", names[0]); cursors.reload() }
        }
    }

    SettingGroup {
        title: "Cursor theme"
        Text {
            readonly property string why: Theme.cursorTheme !== "default" && cursors.list.length && !cursors.themes.includes(Theme.cursorTheme)
                ? Theme.cursorTheme + " isn't installed, so apps use the default cursor (Add a theme below). " : ""
            Layout.fillWidth: true
            Layout.margins: 16
            Layout.bottomMargin: 0
            text: why + "The pointer in Hyprland, GTK and new apps; open apps change when they restart"
            color: Theme.subtext
            wrapMode: Text.Wrap
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        ThemeCards { id: cursors; kind: "cursors"; key: "cursorTheme"; own: Theme.current.cursor || "default" }
        SettingRow {
            label: "Add a theme"
            hint: page.cursorStatus !== "" ? page.cursorStatus : "A downloaded .tar.gz, .tar.xz or .zip (e.g. from store.kde.org or gnome-look.org), or an unpacked folder"
            PillButton { text: "From file…"; onClicked: cursorAdder.pickFile() }
            PillButton { text: "From folder…"; onClicked: cursorAdder.pickFolder() }
        }
    }
    SettingGroup {
        title: "Size"
        SettingRow {
            label: "Pointer size"
            hint: "Shown at its real size. Apps pick it up when they restart"
            Item {   // the chosen theme's pointer at the chosen size
                width: 52; height: 52
                anchors.verticalCenter: parent.verticalCenter
                Image {
                    anchors.centerIn: parent
                    width: Config.appearance.cursorSize; height: width
                    readonly property string name: cursors.chosen
                    readonly property string pic: cursors.list.find(t => t.name === name)?.pics?.[0] ?? ""
                    source: pic ? "file://" + pic : ""
                    sourceSize { width: 96; height: 96 }
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
            }
            ConfigChoice { section: "appearance"; key: "cursorSize"; values: [24, 32, 40, 48] }
        }
    }
    ResetGroup { sections: ["appearance"]; keys: ["iconTheme", "monoTray", "cursorTheme", "cursorSize"] }
}
