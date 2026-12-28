import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Updates & Backups: what is waiting for Hyprism and the system, and restore points for your settings (settings-snapshot).
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    property string repo: ""     // wherever Hyprism was cloned
    Process {
        running: true
        command: ["sh", "-c", 'git -C "$(dirname "$(readlink -f "$HOME/.config/quickshell/shell.qml")")" rev-parse --show-toplevel']
        stdout: StdioCollector { onStreamFinished: page.repo = text.trim() }
    }

    Component.onCompleted: Updates.refresh(false)
    property bool showAll: false
    readonly property var waiting: Array.from(Updates.packages).concat(Array.from(Updates.aur), Array.from(Updates.flatpaks))
    property var firmware: []       // device names with new firmware, from what fwupd already knows
    Process {
        running: true
        command: ["sh", "-c", 'command -v fwupdmgr >/dev/null && timeout 20 fwupdmgr get-updates --json 2>/dev/null </dev/null']
        stdout: StdioCollector { onStreamFinished: { try { page.firmware = (JSON.parse(text).Devices ?? []).map(d => d.Name) } catch (e) { page.firmware = [] } } }
    }
    // what Updates found, in words: the first line is the row's label, the rest its hint
    readonly property var updateText: {
        const u = Updates, notes = []
        if (u.dirty) notes.push("The repo has local edits: Update won't pull until you commit or stash them")
        if (u.ahead > 0) notes.push(u.ahead + " local commit(s) aren't on the channel: Update can't pull")
        if (u.error !== "") return ["Hyprism updates", [u.error].concat(notes).join(". ")]
        if (u.checked === 0) return ["Looking for Hyprism updates…", notes.join(". ")]
        if (u.count === 0) return ["Hyprism is up to date", ["Checked at " + Qt.formatTime(new Date(u.checked), "HH:mm")].concat(notes).join(". ")]
        const more = u.count > 3 ? " · and " + (u.count - 3) + " more" : ""
        return [u.count + (u.count === 1 ? " new change" : " new changes") + " for Hyprism", [u.changes.slice(0, 3).join(" · ") + more].concat(notes).join(". ")]
    }

    // Switching and updating run in a terminal so you see what happens (and git or sudo can ask questions)
    SettingGroup {
        title: "Update"
        SettingRow {
            label: "Channel"
            hint: "Stable gets work that passed the checks. Dev gets the newest work first and can break; you can switch back any time"
            Choice {
                accessibleName: "Update channel"
                enabled: !!page.repo
                options: ["Stable", "Dev"]
                index: Updates.channel === "dev" ? 1 : 0
                extra: Updates.channel === "" && Updates.branch !== "" ? Updates.branch : ""   // another branch: shown, not a choice
                onPicked: i => { const c = ["stable", "dev"][i]; if (c && c !== Updates.channel) page.inTerminal("./install.sh channel " + c) }
            }
        }
        SettingRow {
            label: page.updateText[0]
            hint: page.updateText[1]
            Value { visible: Updates.count > 0; text: Updates.count + " new"; color: Theme.accent; font.weight: Font.DemiBold }
            PillButton { enabled: !Updates.checking && !Updates.checkingSystem; text: enabled ? "Check now" : "Checking…"; onClicked: Updates.refreshAll() }
        }
        SettingRow {   // Quickshell only runs well with the Qt it was built for
            visible: Updates.qt.length === 2
            label: "The desktop needs a newer Quickshell"
            hint: "Yours was made for Qt " + Updates.qt[0] + " and the system has " + Updates.qt[1] + ". An update usually brings it; until then the desktop can restart by itself now and then"
        }
        SettingRow {
            visible: Updates.system > 0
            label: Updates.system + (Updates.system === 1 ? " system update" : " system updates")
            hint: page.showAll ? page.waiting.join("\n") : page.waiting.slice(0, 3).join("\n") + (page.waiting.length > 3 ? "\nand " + (page.waiting.length - 3) + " more" : "")
            PillButton { visible: page.waiting.length > 3; text: page.showAll ? "Show less" : "Show all"; onClicked: page.showAll = !page.showAll }
        }
        SettingRow {
            visible: page.firmware.length > 0
            label: "New firmware for " + page.firmware.join(", ")
            hint: "Installed in a terminal by fwupd; keep the computer plugged in"
            PillButton { text: "Install"; onClicked: Quickshell.execDetached(Actions.inTerminal(["sh", "-c", 'fwupdmgr update; echo; printf "Press Enter to close"; read -r _'])) }
        }
        SettingRow {
            label: "Update everything"
            hint: (Updates.system > 0 ? Updates.summary + " waiting. " : "")
                + "Pulls the latest setup, updates the system and Flatpak apps (snapshot first on Arch), relinks the configs and runs the doctor"
            PillButton { enabled: !!page.repo; text: "Update"; onClicked: Updates.install() }
        }
        SettingRow {
            label: "Re-run the full install"
            hint: "Packages and system settings too; asks before each change and for your password"
            PillButton { enabled: !!page.repo; text: "Run"; onClicked: page.inTerminal("./install.sh") }
        }
        SettingRow {
            label: "Check this computer"
            hint: "Lists missing packages, unlinked or changed configs and services that are off; changes nothing"
            PillButton { enabled: !!page.repo; text: "Run doctor"; onClicked: page.inTerminal("./install.sh doctor") }
        }
    }
    // ---- restore points: copies of settings.json (the newest 10), one per shell start when something changed
    property var points: []
    property string backupNote: ""
    Process {
        id: pointsRead
        running: true
        command: ["settings-snapshot", "list"]
        stdout: StdioCollector { onStreamFinished: { try { page.points = JSON.parse(text) } catch (e) { page.points = [] } } }
    }
    Process {   // one change at a time; the list and a short note follow its result
        id: backup
        property string done: ""
        stderr: StdioCollector { id: backupErr }
        onExited: code => { page.backupNote = code === 0 ? done : backupErr.text.trim().replace(/^settings-snapshot: /, ""); pointsRead.running = true }
    }
    function snapshot(args, done) { backup.done = done; backup.command = ["settings-snapshot"].concat(args); backup.running = true }
    readonly property string exportPath: Quickshell.env("HOME") + "/hyprism-settings.json"
    readonly property var reasons: ({ start: "Desktop start", manual: "Made by you", "before-restore": "Before a restore",
                                      "before-import": "Before an import", displays: "Before a display change", "control-center": "Before the new Control Center", keybinds: "Before a shortcut change",
                                      actions: "Before an action change" })

    SettingGroup {
        title: "Backups"
        SettingRow {
            label: "Your files"
            hint: !Backup.known ? "Looking for a backup program…"
                : Backup.tool === "" ? "No backup program was found. Restore points and snapshots are on this same disk and are lost with it. Pika Backup makes encrypted copies on an external disk or a server"
                : Backup.last === null ? Backup.tool + " is installed; it doesn't say when it last ran"
                : Backup.last === 0 ? Backup.tool + " is installed but hasn't finished a backup yet"
                : Backup.tool + " finished the last backup " + Backup.when
            Component.onCompleted: Backup.refresh()
            Text {
                visible: Backup.warning !== null
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                text: "\u{F0026}"
                color: Theme.warning
                Accessible.role: Accessible.StaticText; Accessible.name: "Needs attention"
                font { family: Theme.iconFont; pixelSize: Theme.glyph }
            }
            PillButton { visible: Backup.known && Backup.tool === ""; text: "Get Pika Backup"; onClicked: Quickshell.execDetached(["xdg-open", "https://apps.gnome.org/PikaBackup/"]) }
        }
        SettingRow {
            label: "Restore points"
            hint: page.backupNote !== "" ? page.backupNote
                : "Your settings are copied when the desktop starts and before big changes; the newest 10 are kept"
            ConfirmButton { visible: page.points.length > 1; enabled: !backup.running; label: "Delete all"; ask: "Delete all " + page.points.length + "?"; onConfirmed: page.snapshot(["delete", "all"], "All restore points are deleted") }
            PillButton { enabled: !backup.running; text: "Make one now"; onClicked: page.snapshot(["take", "manual"], "Restore point made") }
        }
        Repeater {
            model: page.points
            SettingRow {
                required property var modelData
                label: modelData.time
                hint: page.reasons[modelData.reason] ?? modelData.reason
                PillButton { enabled: !backup.running; text: "Restore"; Accessible.name: "Restore " + modelData.time; onClicked: page.snapshot(["restore", modelData.id], "Settings from " + modelData.time + " are back") }
                ConfirmButton { enabled: !backup.running; label: "Delete"; ask: "Delete for good?"; Accessible.name: text + " " + modelData.time; onConfirmed: page.snapshot(["delete", modelData.id], "The restore point from " + modelData.time + " is deleted") }
            }
        }
        SettingRow {
            label: "Export"
            hint: "Saves your settings to " + page.exportPath.replace(Quickshell.env("HOME"), "~") + ", to keep or to use on another computer"
            PillButton { enabled: !backup.running; text: "Export"; onClicked: page.snapshot(["export", page.exportPath], "Saved to " + page.exportPath.replace(Quickshell.env("HOME"), "~")) }
        }
        SettingRow {
            label: "Import"
            hint: "Uses the settings in a file you exported; your current ones become a restore point first"
            TextField { id: importPath; width: 220; placeholder: "~/hyprism-settings.json"; accessibleName: "Settings file to import" }
            PillButton {
                enabled: !backup.running && importPath.text.trim() !== ""
                text: "Import"
                onClicked: page.snapshot(["import", importPath.text.trim().replace(/^~/, Quickshell.env("HOME"))], "Imported")
            }
        }
    }

    function inTerminal(cmd) {
        Quickshell.execDetached(Actions.inTerminal(["sh", "-c", "cd \"$1\" && " + cmd + "; echo; read -p 'Press Enter to close' _", "sh", page.repo]))
    }

    component Value: Text {
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontSize }
    }
}
