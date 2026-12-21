pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// The system dropdown (opened by the cpu / memory / gpu / system-info bar items): every reading this computer
// has, taken from the Metrics service (which measures only while something visible asks), plus the top
// processes and a button for the task manager (Settings > Default Applications, Ctrl+Shift+Esc).
// Layout: four vitals first (CPU, memory, graphics, battery: big figures with a meter each), then the detail in
// titled sections whose figures sit in one four-column grid, each with its label above it.
// A reading the computer lacks does not appear. Warn / critical levels come from Metrics.registry: a vital says
// it in words ("Hot", "Busy"), a detail figure gets "!" / "!!", so a warning never rests on colour alone.
Singleton {
    id: root

    // thin aliases for callers outside this file (the Control Center hardware tile)
    readonly property real cpu: Metrics.has("cpu_temp") ? Metrics.value("cpu_temp") : NaN
    readonly property real gpu: Metrics.has("gpu_temp") ? Metrics.value("gpu_temp") : NaN
    readonly property bool open: popup.open
    property var procs: []            // [{ name, cpu, mem }]
    property bool procsShown: false   // Top processes starts folded so the panel fits a laptop screen

    // what the panel shows: asked for while it is visible, given back with exactly the same list
    readonly property var panelIds: ["cpu", "cpu_core_max", "cpu_temp", "cpu_freq", "gpu", "gpu_temp", "gpu_vram", "gpu_power",
        "dgpu", "dgpu_temp", "dgpu_vram", "dgpu_power", "ram", "swap", "disk", "disk_io", "disk_temp", "net", "net_down", "net_up",
        "battery", "battery_power", "battery_time", "fans", "profile", "uptime", "load"]
    // the Control Center's temperature line needs only the CPU temperature
    readonly property var wantIds: popup.open ? panelIds : ControlCenter.open ? ["cpu_temp"] : []
    property var asked: []
    onWantIdsChanged: { Metrics.unwant(asked); asked = wantIds; Metrics.want(asked, 2, true) }   // true: the System panel is the one reader allowed to ask the sleeping-capable card for numbers

    // "!" at the warn level, "!!" at the critical level (Metrics.registry), so colour is never the only signal
    function flagAt(id, v) {
        const r = Metrics.registry[id]
        return !r || typeof v !== "number" ? "" : r.critical !== undefined && v >= r.critical ? "!!" : r.warn !== undefined && v >= r.warn ? "!" : ""
    }
    function flag(id) { return flagAt(id, Metrics.value(id)) }
    function flagTone(f) { return f === "!!" ? Theme.error : f === "!" ? Theme.warning : Theme.text }
    // a meter's fill: the accent while there is room (ink where the accent is red, so it never reads as an alarm), then the levels
    function fillTone(f) { return f === "!!" ? Theme.error : f === "!" ? Theme.warning : Theme.accentLikeError ? Theme.text : Theme.accent }
    // a vital's word for its worst reading: pairs of [id, word at warn, word at critical]
    function says(pairs) {
        let word = "", worst = 0
        for (const p of pairs) { const f = flag(p[0]); if (f.length > worst) { worst = f.length; word = f === "!!" ? p[2] : p[1] } }
        return { word, tone: flagTone("!!".slice(0, worst)) }
    }
    function temp(id) { return Metrics.has(id) ? Metrics.text(id) + "C" : "" }
    function rate(n) { return Metrics.bytes(n).replace(/([KMG])?B?$/, " $1B/s") }   // 39K -> "39 KB/s"
    function gb(mb) { return (mb / 1024).toFixed(1) }
    readonly property var d: Metrics.data
    // the vitals' graphics card: the second card when it is awake and the busier one, else the built-in one
    readonly property string g: d.dgpu_live && (d.dgpu_live.pct ?? 0) > (d.gpu?.pct ?? 0) ? "dgpu" : "gpu"

    // Task manager: the chosen desktop id, or the first installed of these
    readonly property var taskManagers: ["net.nokyan.Resources", "io.missioncenter.MissionCenter", "org.kde.plasma-systemmonitor", "btop", "htop"]
    readonly property var taskManager: {
        DesktopEntries.applications.values.length   // re-check once the app list has loaded
        const pick = Config.system.taskManager
        if (pick !== "auto") return DesktopEntries.byId(pick)
        for (const id of taskManagers) { const e = DesktopEntries.byId(id); if (e) return e }
        return null
    }
    function openTaskManager() { taskManager?.execute() }   // the view asks its surface to close
    function toggle() { popup.toggle() }

    // top processes: one cheap read every 5 s while the panel is open (pcpu is the share since the process began)
    Process {
        id: psRead
        command: ["ps", "-eo", "pcpu,pmem,comm", "--sort=-pcpu", "--no-headers"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = Math.max(1, Metrics.data.cpu?.cores?.length ?? 1)   // as a share of the whole CPU
                root.procs = text.trim().split("\n").slice(0, 5).map(l => l.trim().split(/\s+/))
                    .map(p => ({ name: p.slice(2).join(" "), cpu: Number(p[0]) / n, mem: Number(p[1]) }))
            }
        }
    }
    Timer { interval: 5000; running: popup.open; repeat: true; triggeredOnStart: true; onTriggered: psRead.running = true }

    // desktop health: problems only, read once each time the panel opens (nothing runs while it is closed).
    // Each line: what failed. The section stays hidden while everything is fine. Crashes aren't counted here:
    // test desktops and config checks leave core dumps too, so the count misleads; Details shows hypr-crashlog.
    property var problems: []
    Process {
        id: healthRead
        command: ["sh", "-c",
            "systemctl --user --failed --plain --no-legend 2>/dev/null | awk '{print \"Your service failed: \" $1}'; "
            + "systemctl --failed --plain --no-legend 2>/dev/null | awk '{print \"System service failed: \" $1}'; "
            + "e=$(hyprctl configerrors 2>/dev/null | grep -c .); [ \"$e\" -gt 0 ] && echo \"Hyprland config: $e error line(s)\"; "
            + "true"]
        stdout: StdioCollector { onStreamFinished: root.problems = text.split("\n").filter(l => l.trim() !== "") }
    }
    Connections { target: popup; function onOpenChanged() { if (popup.open) healthRead.running = true } }
    // the details in a terminal that stays open: failed services and the crash evidence (hypr-crashlog)
    function healthDetails() {
        Quickshell.execDetached(["ghostty", "+new-window", "-e", "sh", "-c",
            "systemctl --user --failed; systemctl --failed; hyprctl configerrors; hypr-crashlog; echo; read -p 'Press Enter to close' _"])
    }

    IpcHandler {
        target: "system"
        function toggle(): void { root.toggle() }
        function taskmanager(): void { root.taskManager?.execute() }
    }

    // ---- panel, under the bar at the right: SystemView is the content ------------------------------------------
    CursorPopup {
        id: popup
        name: "system"
        placement: "topRight"
        boxWidth: view.implicitWidth
        boxHeight: view.implicitHeight
        focusItem: view

        Glass {
            anchors.fill: parent
            strong: true
            radius: Theme.radiusPanel

            SystemView {
                id: view
                shown: popup.open
                anchors.fill: parent
                onClose: popup.hide()
                Keys.onPressed: event => { event.accepted = view.key(event) }
            }
        }
    }
}
