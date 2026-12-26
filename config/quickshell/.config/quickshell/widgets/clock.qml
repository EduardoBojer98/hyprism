import QtQuick
import Quickshell
import qs

// Clock: the whole tile a dial, with a seconds hand while you look at it.
WidgetBody {
    id: b
    ground: Theme.text
    opens: "Open the calendar"
    function go() { Widgets.close(); Calendar.toggle() }
    SystemClock { id: clock; enabled: b.live; precision: SystemClock.Seconds }
    Dial {
        anchors.centerIn: parent
        width: Math.min(b.width, b.height) - Theme.spaceXs * 2
        numerals: true
        hours: clock.hours; minutes: clock.minutes; seconds: Config.widgets.seconds ? clock.seconds : -1
        creep: clock.seconds / 60
    }
}
