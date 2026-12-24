pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Night Light: warms the screens with hyprsunset. Config.nightLight.mode:
//   off · on · schedule (from → to) · sun (sunset → sunrise at the weather location)
// hyprsunset runs as a child that also waits on Quickshell's PID, so the colours go back to
// normal when it's turned off or if qs exits.  qs ipc call nightlight toggle | status
Singleton {
    id: root

    readonly property var cfg: Config.nightLight
    property date now: new Date()
    readonly property var place: Config.weather.locations?.[0] ?? null   // the first saved weather place
    readonly property var sun: place ? sunTimes(now, place.latitude, place.longitude) : null
    readonly property bool active: {
        const m = now.getHours() * 60 + now.getMinutes()
        switch (cfg.mode) {
        case "on": return true
        case "schedule": return within(m, minutes(cfg.from), minutes(cfg.to))
        case "sun": return sun !== null && within(m, sun.set, sun.rise)
        default: return false
        }
    }

    // Between sunrise and sunset (07:00-19:00 at the poles): Appearance's "Auto" mode is light then
    readonly property bool daytime: {
        const m = now.getHours() * 60 + now.getMinutes()
        return sun !== null ? within(m, sun.rise, sun.set) : m >= 420 && m < 1140
    }

    function minutes(hhmm) { const p = String(hhmm).split(":"); return parseInt(p[0]) * 60 + parseInt(p[1]) }
    function within(m, from, to) { return from <= to ? m >= from && m < to : m >= from || m < to }   // wraps midnight
    function clock(m) { m = Math.round(m); return `${String(Math.floor(m / 60) % 24).padStart(2, "0")}:${String(m % 60).padStart(2, "0")}` }

    // Sunrise/sunset in local minutes after midnight (NOAA approximation, ±2 min). null at the poles.
    function sunTimes(date, lat, lon) {
        const rad = Math.PI / 180
        const start = new Date(date.getFullYear(), 0, 0)
        const day = Math.floor((date - start) / 86400000)
        const g = 2 * Math.PI / 365 * (day - 1)
        const eqtime = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g) - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g))
        const decl = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g) + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g)
        const cosH = Math.cos(90.833 * rad) / (Math.cos(lat * rad) * Math.cos(decl)) - Math.tan(lat * rad) * Math.tan(decl)
        if (cosH < -1 || cosH > 1) return null
        const ha = Math.acos(cosH) / rad
        const tz = -date.getTimezoneOffset()
        const inDay = m => (m % 1440 + 1440) % 1440   // a place in a far time zone rises or sets on the other side of midnight here
        return { rise: inDay(720 - 4 * (lon + ha) - eqtime + tz), set: inDay(720 - 4 * (lon - ha) - eqtime + tz) }
    }

    // a look at the warmth for a few seconds, whatever the time (Settings)
    readonly property bool trying: attempt.running
    function tryIt() { attempt.restart() }
    Timer { id: attempt; interval: 6000 }

    function toggle() { Config.set("nightLight", "mode", active ? "off" : "on") }

    Process {
        id: sunset
        property bool pause: false
        running: (root.active || root.trying) && !pause
        command: ["sh", "-c", "hyprsunset -t \"$1\" & p=$!; tail --pid=$PPID -f /dev/null & t=$!; "
                            + "trap 'kill $p $t 2>/dev/null' TERM INT; wait -n $p $t; kill $p $t 2>/dev/null", "sh",
                  String(root.cfg.temperature)]
    }
    // Restart with the new warmth when the slider moves (debounced)
    Connections {
        target: root.cfg
        function onTemperatureChanged() { if (root.active || root.trying) { sunset.pause = true; resume.restart() } }
    }
    Timer { id: resume; interval: 300; onTriggered: sunset.pause = false }

    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = new Date() }

    IpcHandler {
        target: "nightlight"
        function toggle(): void { root.toggle() }
        function status(): string {
            return `${root.active ? "on" : "off"} (mode ${root.cfg.mode}, ${root.cfg.temperature} K`
                 + (root.sun ? `, sunset ${root.clock(root.sun.set)}, sunrise ${root.clock(root.sun.rise)})` : ")")
        }
    }
}
