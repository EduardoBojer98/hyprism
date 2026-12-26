import QtQuick
import qs

// Calendar. Small: today, large, and what comes next. Large: the month, with a dot on days that have something.
WidgetBody {
    id: b
    readonly property date today: Sys.now
    readonly property var next: Calendar.soon[0] ?? null
    opens: "Open the calendar"
    function go() { Widgets.close(); Calendar.toggle() }

    Column {
        visible: !b.tall
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad; topMargin: b.pad - 2 }
        WidgetLabel { text: Calendar.locale.toString(b.today, "dddd"); color: Theme.accent; font.weight: Font.DemiBold }
        WidgetLabel { look: "figure"; text: b.today.getDate(); font.pixelSize: Theme.fontHero; lineHeight: 0.95 }
    }
    Column {
        visible: !b.tall
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: b.pad; bottomMargin: b.pad - 2 }
        WidgetLabel { width: parent.width; text: b.next ? b.next.title : "Nothing coming up"; look: b.next ? "body" : "caption" }
        WidgetLabel {
            readonly property int days: b.next ? Calendar.daysBetween(b.today, b.next.date) : 0
            visible: b.next !== null
            look: "caption"
            text: days === 1 ? "Tomorrow" : days < 7 ? "In " + days + " days" : b.next ? Calendar.locale.toString(b.next.date, "ddd d MMM") : ""
        }
    }

    Column {
        id: month
        visible: b.tall
        anchors { fill: parent; margins: b.pad }
        readonly property int firstDay: Config.calendar.firstDay === "sunday" ? 0 : 1
        readonly property date start: { const f = new Date(b.today.getFullYear(), b.today.getMonth(), 1); return Calendar.addDays(f, -((f.getDay() - firstDay + 7) % 7)) }
        readonly property real cw: width / 7
        readonly property real ch: (height - head.height - names.height) / 6
        WidgetLabel { id: head; height: implicitHeight + Theme.spaceS; look: "title"; text: Calendar.locale.standaloneMonthName(b.today.getMonth()) + " " + b.today.getFullYear() }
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
                    width: month.cw; height: month.ch
                    Rectangle { visible: day.now; anchors.centerIn: parent; width: Math.min(parent.width, parent.height) - 2; height: width; radius: Theme.radius === 0 ? 0 : width / 2; color: Theme.accent }
                    WidgetLabel { anchors.centerIn: parent; text: day.on.getDate(); color: day.now ? Theme.accentText : day.on.getMonth() === b.today.getMonth() ? Theme.text : Theme.muted; font.weight: day.now ? Font.Bold : Font.Normal }
                    Rectangle {
                        visible: !day.now && day.on.getMonth() === b.today.getMonth() && (Calendar.holidays, Calendar.eventsOn(day.on).length > 0)
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                        width: 4; height: 4; radius: 2; color: Theme.accent
                    }
                }
            }
        }
    }
}
