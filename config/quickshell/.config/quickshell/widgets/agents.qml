import QtQuick
import Quickshell
import qs

// Coding agents: Clawd, and the sessions with the ones that need you first; a click goes to one. Large: more of them,
// and how much of your plan is used.
WidgetBody {
    id: b
    readonly property var limits: ClaudeCode.limits.slice(0, 2)
    readonly property int fits: tall ? 5 : 3
    tone: ({ alert: Theme.warning, happy: Theme.success })[ClaudeCode.mood] ?? card.info.tone
    opens: "Open the sessions"
    function go() { Widgets.close(); ClaudeCode.toggle() }
    property bool reading: false
    function read(on) { if (on === reading) return; reading = on; ClaudeCode.readers += on ? 1 : -1; if (on) ClaudeCode.readPlan() }
    onLiveChanged: read(live)
    Component.onCompleted: read(live)
    Component.onDestruction: read(false)
    Item {
        id: head
        width: parent.width; height: Theme.spaceXl * 2 + Theme.spaceM
        Rectangle {
            id: floor
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: Theme.spaceS
            color: Qt.alpha(({ alert: Theme.warning, work: clawd.clay, happy: Theme.success, sleep: Theme.subtext })[ClaudeCode.mood], 0.34)
        }
        WidgetLabel {
            anchors { left: parent.left; leftMargin: b.pad; right: clawd.left; rightMargin: Theme.spaceS; bottom: floor.top; bottomMargin: Theme.spaceS }
            look: "title"
            text: ClaudeCode.waiting === 1 ? "1 session needs you" : ClaudeCode.waiting ? ClaudeCode.waiting + " sessions need you" : ClaudeCode.summary ? ClaudeCode.summary.split(" · ")[0].replace(/^/, "Now ") : "No agent is running"
        }
        ClaudeMascot { id: clawd; anchors { right: parent.right; rightMargin: b.pad; bottom: floor.bottom; bottomMargin: Theme.spaceXs } size: 3; mood: ClaudeCode.mood; frantic: ClaudeCode.frantic }
    }
    Column {
        anchors { left: parent.left; right: parent.right; top: head.bottom; margins: Theme.spaceS; topMargin: Theme.spaceXs }
        Repeater {
            model: ScriptModel { values: ClaudeCode.ids.slice(0, b.fits) }
            WidgetRow {
                id: row
                required property string modelData
                readonly property var s: ClaudeCode.byId[modelData] ?? ({ name: "", mood: "sleep", since: 0, text: "" })
                width: parent.width; height: Math.round((b.height * (b.tall ? 0.68 : 1) - head.height - Theme.spaceS) / b.fits)
                label: s.name + ", " + state_.text
                onClicked: { Widgets.close(); ClaudeCode.show(modelData) }
                Column {
                    anchors { left: parent.left; right: state_.left; leftMargin: Theme.spaceS - 2; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                    WidgetLabel { width: parent.width; text: row.s.name }
                    WidgetLabel { visible: b.tall && text !== ""; width: parent.width; look: "caption"; text: row.s.text }
                }
                WidgetLabel {
                    id: state_
                    anchors { right: parent.right; rightMargin: Theme.spaceS - 2; verticalCenter: parent.verticalCenter }
                    look: "caption"
                    text: ({ alert: "Needs you", work: "Working", happy: "Finished", sleep: "Idle" })[row.s.mood] + ", " + ClaudeCode.age(row.s.since)
                    color: row.s.mood === "alert" ? Theme.warning : Theme.subtext
                }
            }
        }
    }
    WidgetLabel { visible: ClaudeCode.ids.length === 0; anchors { left: parent.left; right: parent.right; top: head.bottom; margins: b.pad; topMargin: Theme.spaceM } look: "caption"; wrapMode: Text.Wrap; text: "Sessions show up here while they run, the ones that need you first." }
    Row {
        id: plan
        visible: b.tall && b.limits.length > 0
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: b.pad }
        spacing: Theme.spaceL
        Repeater {
            model: b.tall ? b.limits : []
            Column {
                id: limit
                required property var modelData
                width: (plan.width - plan.spacing) / 2
                spacing: Theme.spaceXs
                WidgetLabel { width: parent.width; look: "caption"; text: limit.modelData.name + ", " + limit.modelData.used + "% used" }
                ClaudeMeter { width: parent.width; part: limit.modelData.used / 100 }
            }
        }
    }
}
