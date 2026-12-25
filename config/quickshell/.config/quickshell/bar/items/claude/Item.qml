import QtQuick
import qs

// Clawd in the bar: hops while a coding agent waits for you, types while one works, cheers when one has finished and
// sleeps otherwise. Hidden while none runs and no local model is loaded. Click opens the panel.
BarItem {
    id: item
    required property var bar
    actions: bar.cfg
    vertical: bar.vertical
    shown: ClaudeCode.all.length > 0 || ClaudeCode.models.length > 0
    active: ClaudeCode.open
    opens: "claude"
    tip: "Coding agents: " + (ClaudeCode.summary || "a local model is loaded")
    onPressed: ClaudeCode.toggle(item)
    Component.onCompleted: ClaudeCode.readers++
    Component.onDestruction: ClaudeCode.readers--

    Item {   // wide enough for the badge
        width: clawd.width + (badge.visible ? badge.width - 5 : 0); height: 18
        ClaudeMascot {
            id: clawd
            y: parent.height - height
            mood: ClaudeCode.mood
            frantic: ClaudeCode.frantic
        }
        Rectangle {
            id: badge
            readonly property bool alert: ClaudeCode.waiting > 0
            visible: alert || ClaudeCode.finished > 0
            x: clawd.width - 5; y: -4
            width: Math.max(14, mark.implicitWidth + 6); height: 14; radius: Theme.radius === 0 ? 0 : 7
            color: alert ? Theme.error : Theme.success
            Text {
                id: mark
                anchors.centerIn: parent
                text: badge.alert ? ClaudeCode.waiting : "\u{F012C}"
                color: badge.alert ? Theme.errorText : Theme.surfaceColor
                font { family: badge.alert ? Theme.font : Theme.iconFont; pixelSize: Theme.fontBadge; weight: Font.Bold }
            }
        }
    }
}
