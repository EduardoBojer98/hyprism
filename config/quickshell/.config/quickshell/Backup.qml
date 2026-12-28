pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Your files' backup: which program makes it and when it last finished (`backup-status`, ~/.local/bin). Settings > Home
// warns when there is none or it is old; Updates & Backups shows it.
Singleton {
    id: root
    property bool known: false     // nothing is said before the answer is in
    property string tool: ""
    property var last: 0           // seconds since 1970; 0 = never, null = this program doesn't say
    readonly property int warnDays: 14
    readonly property int days: last ? Math.floor((Date.now() / 1000 - last) / 86400) : -1
    readonly property string when: days < 0 ? "" : days === 0 ? "in the last 24 hours" : days === 1 ? "yesterday" : days + " days ago"
    // [title, why] when something is wrong with it, else null
    readonly property var warning: !known ? null
        : tool === "" ? ["No backup of your files", "Restore points and snapshots are on this same disk and are lost with it"]
        : last === 0 ? [tool + " hasn't made a backup yet", "Set it up with an external disk or a server"]
        : days > warnDays ? ["The last backup is " + days + " days old", "Connect the backup disk and open " + tool]
        : null

    function refresh() { look.running = true }
    Process {
        id: look
        command: ["backup-status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const d = JSON.parse(text); root.tool = d.tool; root.last = d.last; root.known = true } catch (e) { root.known = false }
            }
        }
    }
}
