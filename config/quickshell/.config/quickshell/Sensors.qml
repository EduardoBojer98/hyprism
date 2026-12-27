pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

// The system dropdown (opened by the cpu / memory / gpu / system-info bar items): what SystemView shows. Every reading
// this computer has comes from the Metrics service (which measures only while something visible asks), plus the apps
// using it most, one plain sentence on how it is doing, and the task manager (Settings > Default Applications, Ctrl+Shift+Esc).
// A reading the computer lacks does not appear. Warn / critical levels come from Metrics.registry and are always said
// in words ("Hot", "Busy") or marked "!" / "!!", so a warning never rests on colour alone.
Singleton {
    id: root

    // thin aliases for callers outside this file (the Control Center hardware tile)
    readonly property real cpu: Metrics.has("cpu_temp") ? Metrics.value("cpu_temp") : NaN
    readonly property real gpu: Metrics.has("gpu_temp") ? Metrics.value("gpu_temp") : NaN
    readonly property bool open: IslandState.view === "system"
    property var apps: ({ cpu: [], mem: [] })   // the busiest and the largest apps now: [{ name, cpu, mem }] (metrics apps)

    // what the panel shows: asked for while it is visible, given back with exactly the same list
    readonly property var panelIds: ["cpu", "cpu_core_max", "cpu_temp", "cpu_freq", "gpu", "gpu_temp", "gpu_vram", "gpu_power",
        "dgpu", "dgpu_temp", "dgpu_vram", "dgpu_power", "ram", "swap", "disk", "disk_io", "disk_temp", "net", "net_down", "net_up",
        "battery", "battery_power", "battery_time", "fans", "profile", "uptime", "load"]
    // the Control Center's temperature line needs only the CPU temperature
    readonly property var wantIds: open ? panelIds : ControlCenter.open || ControlCenter.edited ? ["cpu_temp"] : []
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
    function toggle(from) { IslandState.toggle("system", from) }

    // the apps using the computer most, all processes of an app together; read only while something shows them
    property int appReaders: 0   // widgets that show them now
    Process {
        running: root.open || root.appReaders > 0
        command: ["metrics", "watch", "apps", "3"]
        stdout: SplitParser { onRead: line => { try { root.apps = JSON.parse(line).apps ?? root.apps } catch (e) {} } }
    }
    // a program's desktop entry (its real name and icon): by id or window class, by the last part of the id (google-chrome), by its command
    function entryOf(name) {
        const all = DesktopEntries.applications.values
        return DesktopEntries.heuristicLookup(name) ?? all.find(e => e.id.split(/[.-]/).pop().toLowerCase() === name.toLowerCase())
            ?? all.find(e => !e.noDisplay && (e.command?.[0] ?? "").split("/").pop() === name) ?? null
    }

    // how the computer is doing, in one sentence: the worst reading, and which app is behind it
    readonly property var verdict: {
        const drive = "The drive", card = "The graphics card"
        const over = [["cpu_temp", "The processor is hot", "The processor is too hot"], [g + "_temp", card + " is hot", card + " is too hot"],
            ["disk_temp", drive + " is hot", drive + " is too hot"], ["ram", "Memory is nearly full", "Memory is full"], ["disk", "The disk is nearly full", "The disk is full"],
            ["cpu", "The processor is busy", "The processor is maxed out"], [g, card + " is busy", card + " is maxed out"], ["swap", "Swap is filling up", "Swap is nearly full"]]
            .map(o => ({ id: o[0], flag: flag(o[0]), text: flag(o[0]) === "!!" ? o[2] : o[1] })).filter(o => o.flag)
        const worst = over.find(o => o.flag === "!!") ?? over[0]
        if (worst) {
            const app = (worst.id.startsWith("cpu") ? apps.cpu.filter(a => a.cpu >= 10) : ["ram", "swap"].includes(worst.id) ? apps.mem : [])[0]
            const figure = worst.id.endsWith("temp") ? temp(worst.id) : Metrics.value(worst.id) + "%"
            return { text: worst.text, flag: worst.flag, sub: figure + (app ? ` \u00B7 ${entryOf(app.name)?.name ?? app.name} uses the most` : "") }
        }
        const mode = ({ "low-power": "Silent", quiet: "Silent", balanced: "Balanced", performance: "Performance" })[Metrics.text("profile")] ?? Metrics.text("profile")
        const sub = [Metrics.has("uptime") ? "On for " + Metrics.text("uptime") : "", mode ? mode + " power mode" : ""].filter(x => x).join(" \u00B7 ")
        return problems.length ? { text: "The desktop has a problem", flag: "!", sub } : { text: Metrics.has("cpu") ? "Everything is fine" : "Reading\u2026", flag: "", sub }
    }
    // a load in a word: the everyday words below the warn level, then the warning's
    function loadWord(id) { const f = flag(id), v = Metrics.value(id); return f === "!!" ? "Maxed out" : f === "!" ? "Busy" : v >= 50 ? "Working hard" : v >= 15 ? "Working" : "Quiet" }
    readonly property var fullest: (d.disk ?? []).reduce((a, m) => !a || m.pct > a.pct ? m : a, null)   // the disk the "disk" reading speaks for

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
    onOpenChanged: if (open) healthRead.running = true
    // the details in a terminal that stays open: failed services and the crash evidence (hypr-crashlog)
    function healthDetails() {
        Quickshell.execDetached(Actions.inTerminal(["sh", "-c",
            "systemctl --user --failed; systemctl --failed; hyprctl configerrors; hypr-crashlog; echo; read -p 'Press Enter to close' _"]))
    }

    GlobalShortcut { appid: "hyprism"; name: "taskmanager"; description: "Task manager"; onPressed: root.taskManager?.execute() }
    IpcHandler {
        target: "system"
        function toggle(): void { root.toggle() }
        function taskmanager(): void { root.taskManager?.execute() }
    }
}
