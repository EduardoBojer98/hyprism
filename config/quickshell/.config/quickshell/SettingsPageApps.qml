import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Default Apps: which app opens web links, mail, folders, documents, pictures, videos, music and archives (xdg-mime).
ColumnLayout {
    id: page
    spacing: 20

    // role -> the types it covers, and the kinds of app that make sense for it: many apps say they open folders or web pages
    readonly property var roles: [
        { name: "Web browser",   mimes: ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"], kinds: ["WebBrowser"] },
        { name: "Mail",          mimes: ["x-scheme-handler/mailto"], kinds: ["Email", "WebBrowser"] },
        { name: "Files",         mimes: ["inode/directory"], kinds: ["FileManager"] },
        { name: "PDF documents", mimes: ["application/pdf"] },
        { name: "Text files",    mimes: ["text/plain"], kinds: ["TextEditor", "IDE", "ConsoleOnly"] },
        { name: "Pictures",      mimes: ["image/png", "image/jpeg", "image/webp", "image/gif"], kinds: ["Viewer", "Photography", "2DGraphics", "RasterGraphics", "WebBrowser"] },
        { name: "Videos",        mimes: ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime"], kinds: ["Video", "Player", "AudioVideo"] },
        { name: "Music",         mimes: ["audio/mpeg", "audio/flac", "audio/ogg", "audio/mp4", "audio/x-wav"], kinds: ["Audio", "Music", "Player", "AudioVideo"] },
        { name: "Archives",      mimes: ["application/zip", "application/x-compressed-tar", "application/x-7z-compressed", "application/x-tar"], kinds: ["Archiving", "Compression"] },
    ]
    property var current: ({})   // mime -> desktop id
    property var able: ({})      // mime -> ids that say they open it
    property bool read: false    // both are read

    Process {   // the system's own lists: mimeinfo.cache in every applications folder
        running: true
        command: ["sh", "-c", 'IFS=:; dirs="${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"; for m in "$@"; do '
            + 'printf "%s\\t%s\\t" "$m" "$(xdg-mime query default "$m")"; for d in $dirs; do sed -n "s|^$m=||p" "$d/applications/mimeinfo.cache" 2>/dev/null | tr -d "\\n"; done; echo; done', "sh"].concat(roles.map(r => r.mimes[0]))
        stdout: StdioCollector {
            onStreamFinished: {
                const c = {}, a = {}, id = d => d.replace(/\.desktop$/, "")
                for (const line of text.split("\n")) {
                    const [m, d, l] = line.split("\t")
                    if (!m) continue
                    c[m] = id(d ?? ""); a[m] = (l ?? "").split(";").filter(x => x).map(id)
                }
                page.current = c; page.able = a; page.read = true
            }
        }
    }

    function candidates(role) {
        const m = role.mimes[0], ids = [...new Set((able[m] ?? []).concat([current[m]]))]
        return ids.map(i => DesktopEntries.byId(i)).filter(e => e && !e.noDisplay && (e.id === current[m] || !role.kinds || role.kinds.some(k => e.categories.includes(k))))
            .sort((a, b) => a.name.localeCompare(b.name))
    }

    SettingGroup {
        Repeater {
            model: page.roles
            SettingRow {
                required property var modelData
                readonly property var apps: page.candidates(modelData)
                label: modelData.name
                hint: !page.read ? "Looking up…" : apps.length === 0 ? "No app for this is installed" : ""
                Dropdown {
                    visible: apps.length > 0
                    width: 240
                    accessibleName: modelData.name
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
            saves: ["apps.terminal"]
            label: "Terminal"
            hint: "Opens with Super+Enter and from the menu. Its look is on the Terminal page"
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
            hint: "What Ctrl+Shift+Esc opens"
            PillButton { text: "Menu Bar"; onClicked: { SettingsApp.show("bar"); SettingsApp.landOn("System monitor") } }
        }
    }
    Text {
        Layout.fillWidth: true
        text: "Every app that opens files or links follows these."
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontLabel }
    }
}
