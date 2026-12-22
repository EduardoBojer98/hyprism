import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Storage: how full each drive is, the biggest folders in your home, and things that are safe to remove. Nothing is
// removed before a second press; system files are removed by the system's own tools, which ask for your password.
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    function size(n) { n = Number(n) || 0; const u = ["B", "KB", "MB", "GB", "TB"]; let i = 0; while (n >= 1000 && i < 4) { n /= 1000; i++ } return (n < 10 && i > 1 ? n.toFixed(1) : Math.round(n)) + " " + u[i] }

    // ---- drives: one row per device (btrfs mounts the same one many times)
    property var drives: []
    Process {
        id: df
        running: true
        command: ["df", "-B1", "--output=source,size,used,avail,fstype,target", "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "overlay", "-x", "squashfs"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}, out = []
                for (const l of text.trim().split("\n").slice(1)) {
                    const p = l.trim().split(/\s+/), at = p.slice(5).join(" ")
                    if (!p[0].startsWith("/dev/") || seen[p[0]] || !(Number(p[1]) > 0) || at.startsWith("/run/user")) continue
                    seen[p[0]] = true
                    out.push({ at: at, name: at === "/" ? "This computer" : at.startsWith("/boot") || at.startsWith("/efi") ? "Start-up files" : at.split("/").pop(), size: +p[1], used: +p[2], free: +p[3] })
                }
                page.drives = out
            }
        }
    }
    SettingGroup {
        title: "Drives"
        Repeater {
            model: page.drives
            ColumnLayout {
                id: drive
                required property var modelData
                readonly property real part: modelData.used / Math.max(1, modelData.used + modelData.free)
                Layout.fillWidth: true
                Layout.margins: Theme.spaceL
                spacing: 8
                RowLayout {
                    Text { Layout.fillWidth: true; text: drive.modelData.name; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold } }
                    Text { text: page.size(drive.modelData.free) + " free of " + page.size(drive.modelData.size); color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } } }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 12
                    radius: Theme.radius === 0 ? 0 : 6
                    color: Theme.fillActive
                    Accessible.role: Accessible.ProgressBar
                    Accessible.name: drive.modelData.name + ", " + Math.round(drive.part * 100) + "% full"
                    Rectangle { width: Math.max(height, parent.width * drive.part); height: parent.height; radius: parent.radius; color: drive.part > 0.9 ? Theme.error : drive.part > 0.8 ? Theme.warning : Theme.accent }
                }
            }
        }
    }

    // ---- clean-up. `size` in bytes; `run` as you, or through pkexec
    property var found: ({})
    property string note: ""
    property bool noteBad: false
    Process {
        id: look
        running: true
        command: ["sh", "-c", 'b() { du -sxB1 "$1" 2>/dev/null | cut -f1; }; '
            + 'echo "trash $(b "${XDG_DATA_HOME:-$HOME/.local/share}/Trash/files")"; echo "thumbs $(b "${XDG_CACHE_HOME:-$HOME/.cache}/thumbnails")"; '
            // what paccache would really remove, not the whole folder: "disk space saved: 2.18 GiB"
            + 'command -v paccache >/dev/null && echo "packages $(LC_ALL=C paccache -dk2 2>/dev/null | sed -n "s/.*saved: \\([0-9.]*\\) \\([KMGT]\\?\\)i\\?B.*/\\1\\2/p" | numfmt --from=iec 2>/dev/null)"; '
            // what is over the 200 MB that stay
            + 'command -v journalctl >/dev/null && echo "logs $(find /var/log/journal -type f -printf "%b\\n" 2>/dev/null | awk "{ s += \\$1 * 512 } END { s -= 209715200; print (s > 0 ? s : 0) }")"; '
            + 'command -v flatpak >/dev/null && echo "flatpak $(flatpak uninstall --unused </dev/null 2>/dev/null | grep -cE "^ *[0-9]+[.]")"']
        stdout: StdioCollector { onStreamFinished: { const o = {}; for (const l of text.trim().split("\n")) { const p = l.split(" "); o[p[0]] = Number(p[1]) || 0 } page.found = o } }
    }
    readonly property var cleans: [
        { id: "trash", name: "Trash", hint: "Files you deleted", run: ["gio", "trash", "--empty"] },
        { id: "packages", name: "Old packages", hint: "Installers of older versions; the last two of each stay, to go back to", run: ["pkexec", "paccache", "-rk2"] },
        { id: "logs", name: "Old system logs", hint: "Keeps the newest 200 MB", run: ["pkexec", "journalctl", "--vacuum-size=200M"] },
        { id: "flatpak", name: "Unused Flatpak parts", hint: "Shared parts no app needs any more", count: true, run: ["flatpak", "uninstall", "--unused", "-y", "--noninteractive"] },
        { id: "thumbs", name: "Picture previews", hint: "Made again when a folder is opened", run: ["sh", "-c", 'rm -rf -- "${XDG_CACHE_HOME:-$HOME/.cache}/thumbnails"'] }
    ]
    Process {
        id: cleaner
        property string what
        stderr: StdioCollector { id: cleanErr }
        onExited: code => {
            page.noteBad = code !== 0
            page.note = code === 0 ? what + ": done" : code === 126 || code === 127 ? what + ": not removed, it needs your password" : what + ": " + (cleanErr.text.trim().split("\n").pop() || "that didn't work")
            look.running = true; df.running = true
        }
    }
    SettingGroup {
        title: "Safe to remove"
        Repeater {
            model: page.cleans.filter(c => page.found[c.id] !== undefined)
            SettingRow {
                id: row
                required property var modelData
                readonly property real amount: page.found[modelData.id] ?? 0
                label: modelData.name
                hint: modelData.hint
                Text { anchors.verticalCenter: parent.verticalCenter; text: row.amount === 0 ? "Nothing" : row.modelData.count ? row.amount + (row.amount === 1 ? " part" : " parts") : page.size(row.amount); color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } } }
                ConfirmButton {
                    label: "Remove"
                    ask: "Remove for good?"
                    Accessible.name: text + " " + row.label
                    enabled: row.amount > 0 && !cleaner.running
                    onConfirmed: { page.note = "Removing…"; page.noteBad = false; cleaner.what = row.label; cleaner.command = row.modelData.run; cleaner.running = true }
                }
            }
        }
        SettingRow {
            visible: page.note !== ""
            label: page.note
            hint: page.noteBad ? "" : "Restore points of the system can keep the space for a while"
        }
    }

    // ---- the biggest folders in your home: slow on a big disk, so it runs at the lowest priority and only here
    property var folders: []
    Process {
        id: du
        running: true
        command: ["sh", "-c", 'cd "$HOME" && nice -n 19 ionice -c 3 du -xB1 -d1 2>/dev/null | sort -rn | head -9']
        stdout: StdioCollector {
            onStreamFinished: page.folders = text.trim().split("\n").map(l => { const i = l.indexOf("\t"); return { size: Number(l.slice(0, i)), path: l.slice(i + 1).replace(/^\.\//, "") } }).filter(f => f.path && f.path !== "." && f.size > 0)
        }
    }
    readonly property var folderNames: ({ ".cache": "Apps' temporary files", ".local": "Apps' own data", ".config": "Settings of your apps", ".var": "Flatpak apps' data", ".mozilla": "Firefox" })
    SettingGroup {
        title: "Biggest folders in your home"
        SettingRow { visible: page.folders.length === 0; label: du.running ? "Measuring…" : "Nothing found"; hint: du.running ? "Up to a minute on a full drive" : "" }
        Repeater {
            model: page.folders
            SettingRow {
                id: folder
                required property var modelData
                label: page.folderNames[modelData.path] ?? modelData.path
                hint: page.folderNames[modelData.path] ? modelData.path : ""
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 120; height: 6; radius: Theme.radius === 0 ? 0 : 3; color: Theme.fillActive
                    Rectangle { width: Math.max(parent.height, parent.width * folder.modelData.size / Math.max(1, page.folders[0]?.size ?? 1)); height: parent.height; radius: parent.radius; color: Theme.accent }
                }
                Text { width: 64; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: page.size(folder.modelData.size); color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } } }
                PillButton { text: "Open"; Accessible.name: "Open " + folder.label; onClicked: Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/" + folder.modelData.path]) }
            }
        }
    }
}
