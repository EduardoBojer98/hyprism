//@ pragma IconTheme Papirus-Dark
//@ pragma UseQApplication
// Desktop shell: a bar and a dock on every screen (Settings decides which), one OSD and one notification stack.
// Started by hypr/modules/autostart.lua; reloads itself when a file here changes.
import Quickshell
import QtQuick

ShellRoot {
    // the bars wait for the theme folders to be read (a few moments), so the first frame is already your theme
    LazyLoader {
        active: Themes.ready
        Variants {
            model: Quickshell.screens

            Scope {
                required property ShellScreen modelData

                Island { screen: modelData }   // the Dynamic Island replaces the bar (redesign D1)
                LazyLoader { active: Theme.dockShownOn(modelData); Dock { screen: modelData } }
                HotCorners { screen: modelData }
            }
        }
    }

    Osd {}
    SnapPreview {}   // where a window dragged to a screen edge will land
    BatteryWarning {}
    ThemeSync {}
    SettingsSync {}   // settings.json -> hypridle, input, displays, monswitch files
    // Create the singletons with IPC handlers now, so `qs ipc call …` works before first use
    Component.onCompleted: { Machine.asus; Displays.monitors; Launcher.category = "All"; SettingsApp.open = false; Clipboard.filter = ""; Caffeine.minutes = 0; NightLight.now = new Date(); ControlCenter.view.reset(); Flyouts.all; UtilityMenu.host; PowerMenu.open; Cheatsheet.open; Welcome.open; Inputs.touchpad; Sys.recording; Notifications.unread; NotificationCenter.unfolded = ({}); MissionControl.selected = -1; Calendar.month = new Date(); Widgets.open; WidgetData.restored; Wallpapers.images; WallpaperColours.own; WindowMenu.addr; Pins.maxPins; CapturePanel.open; ScreenPicker.stage; AltTab.open; Actions.all; BarFocus.active
        Quickshell.execDetached(["settings-snapshot", "take", "start"])   // a restore point per start, when settings changed
    }
}
