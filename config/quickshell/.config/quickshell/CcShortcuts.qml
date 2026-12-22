pragma Singleton
import Quickshell
import QtQuick

// The Control Center's shortcuts (Config.controlCenter.shortcuts), shared by its foot (ControlCenterShortcuts) and
// the editor in Settings. One is { kind: "app" | "action" | "settings" | "command", id, label?, icon?, command? }.
Singleton {
    readonly property int max: 6   // the foot fits this many and its edit button on one row at the narrowest panel
    readonly property var kinds: ["app", "action", "settings", "command"]
    readonly property var kindNames: ["App", "Action", "Settings page", "Command"]
    readonly property var list: Array.from(Config.controlCenter.shortcuts ?? [])

    // what to draw and say for one: { label, glyph, icon (an app's icon name), ok }
    function describe(s) {
        if (s?.kind === "app") {
            const e = DesktopEntries.byId(s.id)
            return { label: e?.name ?? s.id, glyph: "\u{F003B}", icon: e?.icon ?? "", ok: !!e }
        }
        if (s?.kind === "action") {
            const a = Actions.get(s.id)
            return { label: a?.name ?? s.id, glyph: a?.icon || "\u{F140B}", icon: "", ok: Actions.available(a) }
        }
        if (s?.kind === "settings") {
            const p = SettingsApp.allSections.find(x => x.id === s.id)
            return { label: p ? p.name + " settings" : "Settings", glyph: p?.glyph ?? "\u{F0493}", icon: "", ok: true }
        }
        return { label: s?.label || s?.command || "Command", glyph: s?.icon || "\u{F018D}", icon: "", ok: !!s?.command }
    }

    function run(s) {
        if (s.kind === "app") DesktopEntries.byId(s.id)?.execute()
        else if (s.kind === "action") Actions.run(s.id)
        else if (s.kind === "settings") SettingsApp.show(s.id)
        else if (s.kind === "command" && s.command) Quickshell.execDetached(["sh", "-c", "eval \"$1\"", "sh", s.command])   // the command is $1, never glued into the string
    }

    function save(l) { Config.set("controlCenter", "shortcuts", l) }
}
