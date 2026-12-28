import QtQuick
import qs

// Calendar. Small: today, large. Wide: today and what comes next. Large: the month, with a dot on days that have something;
// taller: the coming days under it.
WidgetBody {
    id: b
    readonly property date today: Sys.now
    readonly property var next: Calendar.soon[0] ?? null
    opens: "Open the calendar"
    function go() { Widgets.close(); Calendar.toggle() }
    function away(d) {
        const n = Calendar.daysBetween(today, d)
        return n <= 0 ? "Today" : n === 1 ? "Tomorrow" : n < 7 ? "In " + n + " days" : Calendar.locale.toString(d, "ddd d MMM")
    }

    Column {
        id: now
        visible: !b.tall
        anchors { left: parent.left; top: parent.top; margins: b.pad; topMargin: b.tiny ? (b.height - height) / 2 : b.pad - 4 }
        width: b.wide ? b.width * 0.34 : b.width - b.pad * 2
        WidgetLabel { width: parent.width; horizontalAlignment: b.tiny ? Text.AlignHCenter : Text.AlignLeft; text: Calendar.locale.toString(b.today, b.tiny ? "ddd" : "dddd"); color: b.tone; font.weight: Font.DemiBold }
        WidgetLabel { width: parent.width; horizontalAlignment: b.tiny ? Text.AlignHCenter : Text.AlignLeft; look: "figure"; text: b.today.getDate(); lineHeight: 0.92; font { pixelSize: Math.round(b.card.panel.unit * (b.tiny ? 0.5 : 0.78)); weight: Font.Bold } }
        WidgetLabel { visible: b.wide; width: parent.width; text: Calendar.locale.standaloneMonthName(b.today.getMonth()); color: Theme.subtext }
    }
    Coming {   // one line under today, or a list beside it
        visible: !b.tall && !b.tiny
        x: b.wide ? now.x + now.width + Theme.spaceS : b.pad
        width: b.width - x - b.pad
        height: b.wide ? b.height - b.pad * 2 : implicitHeight
        y: b.wide ? b.pad : b.height - height - b.pad + 2
        fits: b.wide ? 3 : 1
    }

    Column {
        id: month
        visible: b.tall
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad }
        height: b.rows > 4 ? b.height * 0.63 : b.height - b.pad * 2
        readonly property int firstDay: Config.calendar.firstDay === "sunday" ? 0 : 1
        readonly property date start: { const f = new Date(b.today.getFullYear(), b.today.getMonth(), 1); return Calendar.addDays(f, -((f.getDay() - firstDay + 7) % 7)) }
        readonly property real cw: width / 7
        readonly property real ch: (height - head.height - names.height) / 6
        Item {
            id: head
            width: parent.width; height: name.implicitHeight + Theme.spaceS
            WidgetLabel { id: name; text: Calendar.locale.standaloneMonthName(b.today.getMonth()); font { pixelSize: Theme.fontHeading; weight: Font.Bold } }
            WidgetLabel { anchors { left: name.right; leftMargin: Theme.spaceS; baseline: name.baseline } look: "title"; text: b.today.getFullYear(); color: b.tone }
        }
        Row {
            id: names
            Repeater { model: 7; WidgetLabel { required property int index; width: month.cw; horizontalAlignment: Text.AlignHCenter; look: "caption"; text: Calendar.locale.dayName((index + month.firstDay) % 7, Locale.ShortFormat).slice(0, 2) } }
        }
        Grid {
            columns: 7
            Repeater {
                model: b.tall ? 42 : 0
                Item {
                    id: day
                    required property int index
                    readonly property date on: Calendar.addDays(month.start, index)
                    readonly property bool now: Calendar.sameDay(on, b.today)
                    readonly property bool inside: on.getMonth() === b.today.getMonth()
                    width: month.cw; height: month.ch
                    Rectangle { visible: day.now; anchors.centerIn: parent; width: Math.min(parent.width, parent.height) - 2; height: width; radius: Theme.radius === 0 ? 0 : width / 2; color: b.tone }
                    WidgetLabel { anchors.centerIn: parent; text: day.on.getDate(); color: day.now ? Theme.base : !day.inside ? Theme.muted : [0, 6].includes(day.on.getDay()) ? Theme.subtext : Theme.text; font.weight: day.now ? Font.Bold : Font.Medium }
                    Rectangle {
                        visible: !day.now && day.inside && (Calendar.holidays, Calendar.eventsOn(day.on).length > 0)
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
                        width: 5; height: 5; radius: 2.5; color: b.tone
                    }
                }
            }
        }
    }
    Rectangle { id: rule; visible: b.rows > 4; anchors { left: month.left; right: month.right; top: month.bottom; topMargin: Theme.spaceS } height: 1; color: Theme.stroke }
    Coming { visible: b.rows > 4; anchors { left: month.left; right: month.right; top: rule.bottom; topMargin: Theme.spaceS; bottom: parent.bottom; bottomMargin: b.pad } fits: 4 }

    component Coming: Item {
        id: coming
        property int fits: 1
        readonly property var list: Calendar.soon.slice(0, fits)
        implicitHeight: words.implicitHeight
        WidgetLabel { visible: coming.list.length === 0; width: parent.width; anchors.verticalCenter: parent.verticalCenter; look: "caption"; wrapMode: Text.Wrap; text: "Nothing coming up" }
        Column {
            id: words
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            spacing: coming.fits > 1 ? Theme.spaceS : 0
            Repeater {
                model: coming.list
                Item {
                    id: event
                    required property var modelData
                    width: words.width; height: what.height
                    Rectangle { id: bar; width: 4; height: parent.height; radius: 2; color: event.modelData.kind === "own" ? Theme.accent2 : event.modelData.kind === "holiday" ? b.tone : Theme.muted }
                    Column {
                        id: what
                        anchors { left: bar.right; leftMargin: Theme.spaceS; right: parent.right }
                        WidgetLabel { width: parent.width; text: event.modelData.title; font.weight: Font.Medium }
                        WidgetLabel { width: parent.width; look: "caption"; text: b.away(event.modelData.date) }
                    }
                }
            }
        }
    }
}
