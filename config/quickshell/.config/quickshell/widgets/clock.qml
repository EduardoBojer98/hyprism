import QtQuick
import Quickshell
import qs

// Clock. Square: the whole tile a dial, with a seconds hand while you look at it. Wide: large figures in the light of the
// hour (dawn, day, dusk, night), and how much of the day has gone.
WidgetBody {
    id: b
    readonly property bool dial: cols === rows
    readonly property real passed: (clock.hours * 60 + clock.minutes) / 1440
    ground: dial ? Theme.text : Theme.glassStrong
    full: dial
    tone: Theme.hue(clock.hours < 5 ? 245 : clock.hours < 9 ? 28 : clock.hours < 17 ? 205 : clock.hours < 21 ? 330 : 245)
    opens: "Open the calendar"
    function go() { Widgets.close(); Calendar.toggle() }
    SystemClock { id: clock; enabled: b.live; precision: SystemClock.Seconds }
    Dial {
        visible: b.dial
        anchors.centerIn: parent
        width: Math.min(b.width, b.height) - Theme.spaceXs * 2
        numerals: b.cols > 1
        hours: clock.hours; minutes: clock.minutes; seconds: Config.widgets.seconds ? clock.seconds : -1
        creep: clock.seconds / 60
        spin: b.wake
    }
    WidgetLabel {
        id: time
        visible: !b.dial
        anchors { left: parent.left; right: parent.right; margins: b.pad }
        y: b.rows === 1 ? (parent.height - font.pixelSize * 1.2 - date.height) / 2 : b.pad - Theme.spaceS
        look: "figure"
        text: Sys.time(clock.date)
        fontSizeMode: Text.HorizontalFit
        font { pixelSize: Math.round(b.height * (b.rows === 1 ? 0.46 : 0.5)); weight: Font.Bold }
    }
    WidgetLabel {
        id: date
        visible: !b.dial
        anchors { left: time.left; right: time.right }
        y: time.y + time.font.pixelSize * 1.2
        look: b.rows === 1 ? "caption" : "title"
        text: Calendar.locale.toString(clock.date, b.rows === 1 ? "ddd d MMM" : "dddd, d MMMM")
        color: b.rows === 1 ? Theme.subtext : b.tone
    }
    Row {   // the day in 24 marks: those behind you are lit
        id: marks
        visible: !b.dial && b.rows > 1
        anchors { left: time.left; right: time.right; bottom: parent.bottom; bottomMargin: b.pad }
        spacing: 3
        Repeater {
            model: marks.visible ? 24 : 0
            Rectangle {
                required property int index
                readonly property real part: Math.max(0, Math.min(1, b.passed * 24 * b.wake - index))
                width: (marks.width - marks.spacing * 23) / 24; height: Theme.spaceM; radius: Theme.radius === 0 ? 0 : 3
                color: Theme.fillActive
                Rectangle { width: parent.width * parent.part; height: parent.height; radius: parent.radius; color: b.tone }
            }
        }
    }
}
