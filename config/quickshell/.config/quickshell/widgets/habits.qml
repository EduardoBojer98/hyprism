import QtQuick
import QtQuick.Controls
import qs
import "../WidgetSums.js" as Sums

// Habits: what you want to do every day (WidgetData). A click marks today; the flame counts the days in a row. Square: how
// many are done today. Wide: the last seven days of each. Large: more of them, and a line to add one.
WidgetBody {
    id: b
    readonly property var list: WidgetData.habits
    readonly property string today: Sums.key(Sys.now)
    readonly property int done: list.filter(h => h.days.includes(today)).length
    readonly property int fits: Math.max(1, Math.floor((body.height + body.spacing) / (Theme.controlHeight + Theme.spaceS + body.spacing)))
    function toneOf(i) { return Theme.hue(28 + i * 67) }
    opens: list.length === 0 && !tall ? "Add a habit" : ""
    function go() { Widgets.close(); SettingsApp.show("widgets"); SettingsApp.landOn("Habits") }
    WidgetHead { id: head; anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad } glyph: "\u{F0238}"; title: "Habits"; note: b.wide && b.list.length ? b.done + " of " + b.list.length + " today" : ""; tone: b.tone }
    WidgetLabel { visible: b.list.length === 0; anchors { left: head.left; right: head.right; top: head.bottom; topMargin: Theme.spaceS } look: "caption"; wrapMode: Text.Wrap; text: b.tall ? "Add something you want to do every day." : "Click to add something you want to do every day." }

    WidgetRing {
        visible: b.cols === 2 && b.list.length > 0
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: b.pad }
        width: b.height - head.height - b.pad * 2 - Theme.spaceM
        value: b.done / Math.max(1, b.list.length) * b.wake
        tone: b.tone
        Column {
            anchors.centerIn: parent
            WidgetLabel { anchors.horizontalCenter: parent.horizontalCenter; look: "figure"; text: b.done + "/" + b.list.length; font.weight: Font.Bold }
            WidgetLabel { anchors.horizontalCenter: parent.horizontalCenter; look: "caption"; text: b.done === b.list.length ? "All done" : "today" }
        }
    }
    Column {
        id: body
        visible: b.wide
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: b.tall ? entry.top : parent.bottom; margins: b.pad - Theme.spaceS; topMargin: Theme.spaceS; bottomMargin: Theme.spaceS }
        spacing: 2
        Repeater {
            model: b.wide ? b.list.slice(0, b.fits) : []
            WidgetRow {
                id: row
                required property var modelData
                required property int index
                readonly property bool on: modelData.days.includes(b.today)
                readonly property int run: Sums.streak(modelData.days, Sys.now)
                readonly property color hue: b.toneOf(index)
                width: body.width; height: Theme.controlHeight + Theme.spaceS
                label: modelData.name + (on ? ", done today. " : ", not done yet. ") + run + " days in a row"
                onClicked: WidgetData.tickHabit(index, b.today)
                WidgetLabel { anchors { left: parent.left; leftMargin: Theme.spaceS; right: week.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter } text: row.modelData.name; font.weight: Font.Medium }
                Row {
                    id: week
                    anchors { right: streak.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                    spacing: 5
                    Repeater {
                        model: 7
                        Rectangle {
                            id: cell
                            required property int index
                            readonly property bool now: index === 6
                            readonly property bool on: row.modelData.days.includes(Sums.key(Sums.back(Sys.now, 6 - index)))
                            anchors.verticalCenter: parent.verticalCenter
                            width: now ? Theme.glyphL + 2 : Theme.glyphS; height: width; radius: Theme.radius === 0 ? 0 : width * 0.34
                            color: on ? row.hue : Qt.alpha(row.hue, 0.16)
                            border { width: now && !on ? 1.5 : 0; color: row.hue }
                            Text { visible: cell.now && cell.on; anchors.centerIn: parent; text: "\u{F012C}"; color: Theme.base; font { family: Theme.iconFont; pixelSize: Theme.glyphS } }
                        }
                    }
                }
                Row {
                    id: streak
                    anchors { right: parent.right; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                    width: Theme.spaceXl + Theme.spaceS; spacing: 2
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "\u{F0238}"; color: row.run > 0 ? Theme.hue(28) : Theme.muted; font { family: Theme.iconFont; pixelSize: Theme.glyphS } }
                    WidgetLabel { anchors.verticalCenter: parent.verticalCenter; text: row.run; color: row.run > 0 ? Theme.text : Theme.muted; font.weight: Font.DemiBold }
                }
            }
        }
    }
    TextField {
        id: entry
        visible: b.tall
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: b.pad - Theme.spaceXs }
        placeholder: "Add a habit"
        onAccepted: { WidgetData.addHabit(text); text = "" }
    }
}
