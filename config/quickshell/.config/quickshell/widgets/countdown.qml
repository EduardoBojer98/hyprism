import QtQuick
import qs
import "../WidgetSums.js" as Sums

// Countdown: the days until something you look forward to (WidgetData, set in Settings > Widgets), or until the next day off
// when you have added nothing. Wide: the nearest large, and the ones after it.
WidgetBody {
    id: b
    readonly property var list: {
        const own = WidgetData.countdowns.map(c => ({ name: c.name, days: Calendar.daysBetween(Sys.now, Sums.day(c.date)), date: Sums.day(c.date) })).filter(c => c.days >= 0)
        return own.length ? own : Calendar.soon.filter(e => e.kind === "holiday").map(e => ({ name: e.title, days: Calendar.daysBetween(Sys.now, e.date), date: e.date }))
    }
    readonly property var first: list[0] ?? null
    readonly property color ink: Theme.onImage
    full: true
    opens: "Choose the days"
    function go() { Widgets.close(); SettingsApp.show("widgets"); SettingsApp.landOn("Countdown") }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient { GradientStop { position: 0; color: Qt.darker(b.tone, 1.35) } GradientStop { position: 1; color: Qt.darker(Theme.hue(262), 2.1) } }
    }
    Repeater {   // rings going out from the corner, like something getting closer
        model: 4
        Rectangle {
            required property int index
            readonly property real r: b.card.panel.unit * (0.55 + index * 0.5) * (0.7 + 0.3 * b.wake)
            x: b.width - r; y: b.height - r; width: r * 2; height: r * 2; radius: r
            color: "transparent"
            border { width: 1.5; color: Qt.alpha(b.ink, 0.2 - index * 0.04) }
        }
    }
    WidgetLabel { visible: b.first === null; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: b.pad } wrapMode: Text.Wrap; color: b.ink; text: "Click to add a day to look forward to" }
    Row {
        visible: b.first !== null && b.rows === 1
        anchors { left: parent.left; leftMargin: b.pad; verticalCenter: parent.verticalCenter }
        spacing: Theme.spaceM
        WidgetLabel { id: small; look: "figure"; color: b.ink; text: b.first?.days ?? 0; font { pixelSize: Math.round(b.height * 0.5); weight: Font.Bold } }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            WidgetLabel { width: b.width - small.width - b.pad * 2 - Theme.spaceM; color: b.ink; text: b.first?.name ?? ""; font.weight: Font.DemiBold }
            WidgetLabel { look: "caption"; color: Qt.alpha(b.ink, 0.8); text: b.first?.days === 0 ? "Today" : b.first?.days === 1 ? "day left" : "days left" }
        }
    }
    Column {
        visible: b.first !== null && b.rows > 1
        x: b.pad; width: (b.wide ? b.width / 2 : b.width) - b.pad * 1.5
        y: b.pad - Theme.spaceS
        WidgetLabel { look: "figure"; color: b.ink; text: b.first?.days === 0 ? "Today" : b.first?.days ?? ""; font { pixelSize: Math.round(b.card.panel.unit * (b.first?.days === 0 ? 0.46 : 0.86)); weight: Font.Bold } }
        WidgetLabel { visible: b.first?.days !== 0; color: Qt.alpha(b.ink, 0.8); text: b.first?.days === 1 ? "day until" : "days until"; topPadding: -Theme.spaceS }
    }
    Column {
        visible: b.first !== null && b.rows > 1
        anchors { left: parent.left; bottom: parent.bottom; margins: b.pad }
        width: (b.wide ? b.width / 2 : b.width) - b.pad * 1.5
        WidgetLabel { width: parent.width; look: "title"; color: b.ink; text: b.first?.name ?? "" }
        WidgetLabel { width: parent.width; look: "caption"; color: Qt.alpha(b.ink, 0.8); text: b.first ? Calendar.locale.toString(b.first.date, "ddd d MMMM") : "" }
    }
    Column {
        visible: b.wide
        anchors { left: parent.horizontalCenter; right: parent.right; rightMargin: b.pad; verticalCenter: parent.verticalCenter }
        spacing: Theme.spaceS
        Repeater {
            model: b.wide ? b.list.slice(1, 4) : []
            Rectangle {
                id: later
                required property var modelData
                width: parent.width; height: Theme.controlHeight + Theme.spaceS; radius: Theme.radiusSmall; color: Qt.rgba(0, 0, 0, 0.24)
                WidgetLabel { anchors { left: parent.left; right: left_.left; leftMargin: Theme.spaceM; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter } color: b.ink; text: later.modelData.name }
                WidgetLabel { id: left_; anchors { right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter } color: b.ink; text: later.modelData.days; font.weight: Font.Bold }
            }
        }
    }
}
