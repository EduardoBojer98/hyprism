import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Default Apps: which app opens web links, folders, PDFs and text files (xdg-mime).
ColumnLayout {
    id: page
    spacing: 20

    // role -> mime types it covers and how to recognise candidate apps by desktop category
    readonly property var roles: [
        { name: "Web browser",  mimes: ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"], category: "WebBrowser" },
        { name: "Files",        mimes: ["inode/directory"], category: "FileManager" },
        { name: "PDF documents", mimes: ["application/pdf"], ids: ["org.kde.okular", "org.gnome.Papers", "firefox", "google-chrome"] },
        { name: "Text files",   mimes: ["text/plain"], category: "TextEditor", ids: ["org.gnome.TextEditor", "com.microsoft.VSCode", "org.kde.kate"] },
        { name: "Images",       mimes: ["image/png", "image/jpeg", "image/webp"], category: "Viewer" },
    ]
    property var current: ({})   // mime -> desktop id

    Process {
        running: true
        command: ["sh", "-c", "for m in x-scheme-handler/http inode/directory application/pdf text/plain image/png; do echo \"$m $(xdg-mime query default $m)\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const c = {}
                for (const line of text.trim().split("\n")) { const [m, d] = line.split(" "); c[m] = (d ?? "").replace(/\.desktop$/, "") }
                page.current = c
            }
        }
    }

    function candidates(role) {
        return DesktopEntries.applications.values.filter(e => !e.noDisplay &&
            ((role.category && e.categories.includes(role.category)) || (role.ids ?? []).includes(e.id)))
    }

    SettingGroup {
        Repeater {
            model: page.roles
            SettingRow {
                required property var modelData
                readonly property var apps: page.candidates(modelData)
                label: modelData.name
                Dropdown {
                    width: 240
                    options: apps.map(e => e.name)
                    current: DesktopEntries.byId(page.current[modelData.mimes[0]] ?? "")?.name ?? (page.current[modelData.mimes[0]] || "Not set")
                    onPicked: v => {
                        const app = apps.find(e => e.name === v)
                        if (!app) return
                        Quickshell.execDetached(["xdg-mime", "default", app.id + ".desktop", ...modelData.mimes])
                        const c = Object.assign({}, page.current); c[modelData.mimes[0]] = app.id; page.current = c
                    }
                }
            }
        }
        SettingRow {
            label: "Terminal"
            hint: "Opens with Super+Enter and from the menu. Ghostty's look and the shell: Settings › Terminal"
            Dropdown {
                width: 240
                // terminals with a known "new window" command; apps.terminal keeps any other command you set
                readonly property var known: [{ id: "com.mitchellh.ghostty", cmd: "ghostty +new-window" }, { id: "org.wezfurlong.wezterm", cmd: "wezterm start" },
                                              { id: "kitty", cmd: "kitty" }, { id: "Alacritty", cmd: "alacritty" }, { id: "foot", cmd: "foot" },
                                              { id: "org.gnome.Ptyxis", cmd: "ptyxis --new-window" }, { id: "org.kde.konsole", cmd: "konsole" }]
                readonly property var installed: known.filter(t => DesktopEntries.byId(t.id))
                options: installed.map(t => DesktopEntries.byId(t.id).name)
                current: DesktopEntries.byId(installed.find(t => t.cmd === Config.apps.terminal)?.id ?? "")?.name ?? Config.apps.terminal
                onPicked: v => { const t = installed.find(t => DesktopEntries.byId(t.id).name === v); if (t) Config.set("apps", "terminal", t.cmd) }
            }
        }
        SettingRow {
            label: "Task manager"
            hint: "Opens with Ctrl+Shift+Esc or a click on the temperatures in the bar"
            Dropdown {
                width: 240
                readonly property var installed: Sensors.taskManagers.map(id => DesktopEntries.byId(id)).filter(e => e)
                readonly property string saved: Config.system.taskManager
                readonly property string missing: saved !== "auto" && !DesktopEntries.byId(saved) ? saved + " (not installed)" : ""
                options: ["Automatic"].concat(installed.map(e => e.name), missing ? [missing] : [])
                current: saved === "auto" ? "Automatic" : (DesktopEntries.byId(saved)?.name ?? missing)
                onPicked: v => Config.set("system", "taskManager", v === "Automatic" ? "auto" : installed.find(e => e.name === v)?.id ?? saved)
            }
        }
    }
    Text {
        Layout.fillWidth: true
        text: "Saved in ~/.config/mimeapps.list."
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontLabel }
    }
}
