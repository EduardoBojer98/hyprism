import QtQuick
import qs

// Coding agents: Clawd on his floor, lit by how things stand; he hops while a session waits for you. Click opens the
// panel, right-click goes straight to the session that has waited longest.
DockBody {
    id: b
    readonly property color light: ({ alert: Theme.warning, work: clawd.clay, happy: Theme.success, sleep: ink })[ClaudeCode.mood]
    tip: "Coding agents: " + (ClaudeCode.summary || "none running")
    shown: ClaudeCode.all.length > 0 || w.opt("idle") !== "hide"
    badge: ClaudeCode.waiting > 0 ? String(ClaudeCode.waiting) : ClaudeCode.finished > 0 ? "✓" : ""
    badgeTone: ClaudeCode.waiting > 0 ? Theme.error : Theme.success
    function primary() { ClaudeCode.toggle(dock.screen?.name ?? "") }
    function secondary() { ClaudeCode.next() }
    Component.onCompleted: ClaudeCode.readers++
    Component.onDestruction: ClaudeCode.readers--
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Math.round(b.s * 0.24)
        color: Qt.alpha(b.light, ClaudeCode.mood === "sleep" ? 0.12 : 0.4)
        Behavior on color { ColorAnimation { duration: Theme.anim } }
    }
    ClaudeMascot {
        id: clawd
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Math.round(b.s * 0.13) }
        size: b.s * 0.78 / 16
        mood: ClaudeCode.mood
        frantic: ClaudeCode.frantic
    }
}
