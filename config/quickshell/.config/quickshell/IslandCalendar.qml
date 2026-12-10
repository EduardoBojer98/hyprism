import QtQuick

// The island's clock and calendar: today, the month grid (Calendar.qml's month, holidays, observances and moon
// phases: real sources only), and what the chosen day holds. Personal calendars have no source yet, so none are
// shown. The big time is not drawn here: Island.qml grows the collapsed pill's time into `timeSlot`.
Item {
    id: v
    property bool shown: false
    readonly property Item timeSlot: time
    readonly property int pad: Theme.islandPad
    readonly property var cal: Calendar
    readonly property int firstDay: cal.c.firstDay === "sunday" ? 0 : 1
    readonly property real cell: (width - pad * 2) / 7
    readonly property int rowH: 34
    readonly property date start: {   // the first cell: the week's first day on or before the 1st
        const m = cal.month, first = new Date(m.getFullYear(), m.getMonth(), 1)
        return cal.addDays(first, -((first.getDay() - firstDay + 7) % 7))
    }
    readonly property var dayEvents: { cal.holidays; cal.c.holidays; cal.c.observances; cal.c.moon; return cal.eventsOn(cal.selected) }

    implicitWidth: 352
    implicitHeight: grid.y + rowH * 6 + 12 + 20 + pad - 4

    onShownChanged: if (shown) cal.goToday()

    // where the time lands: 40 px figures, top left
    Item { id: time; x: v.pad; y: v.pad - 6; width: 104; height: 48 }

    // where the media chip waits while the calendar is open (Island.qml): top right, beside the time
    Item { id: chip; x: v.width - v.pad - 26; y: v.pad + 4; width: 26; height: 26 }
    readonly property Item artChip: chip

    IslandPart {
        shown: v.shown; order: 0
        x: v.pad; y: v.pad + 44; width: v.width - v.pad * 2; height: 18
        Text {
            text: Qt.formatDate(Sys.now, "dddd, d MMMM yyyy")
            color: Theme.islandDim
            font { family: Theme.font; pixelSize: 13 }
        }
    }
    // the month and its arrows
    IslandPart {
        id: head
        shown: v.shown; order: 1
        x: v.pad; y: v.pad + 76; width: v.width - v.pad * 2; height: 30
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDate(v.cal.month, "MMMM") + "  "
            color: Theme.islandInk
            font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold }
            Text {
                anchors { left: parent.right; baseline: parent.baseline }
                text: Qt.formatDate(v.cal.month, "yyyy")
                color: Theme.islandFaint
                font { family: Theme.font; pixelSize: 15 }
            }
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 2
            Rectangle {
                // back to this month, only away from it
                visible: v.cal.month.getMonth() !== Sys.now.getMonth() || v.cal.month.getFullYear() !== Sys.now.getFullYear()
                anchors.verticalCenter: parent.verticalCenter
                width: todayText.implicitWidth + 20; height: 26; radius: 13
                color: todayArea.containsMouse ? Theme.islandFillStrong : Theme.islandFill
                Text { id: todayText; anchors.centerIn: parent; text: "Today"; color: Theme.islandInk; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
                MouseArea { id: todayArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: v.cal.goToday() }
            }
            IslandButton { size: 30; glyphSize: Theme.glyph; glyph: "\u{F0141}"; label: "Previous month"; onClicked: v.cal.shift(-1) }
            IslandButton { size: 30; glyphSize: Theme.glyph; glyph: "\u{F0142}"; label: "Next month"; onClicked: v.cal.shift(1) }
        }
    }
    // weekday initials
    IslandPart {
        shown: v.shown; order: 2
        x: v.pad; y: head.y + 40; width: v.cell * 7; height: 16
        Repeater {
            model: 7
            Text {
                required property int index
                x: index * v.cell; width: v.cell
                horizontalAlignment: Text.AlignHCenter
                text: v.cal.locale.dayName((index + v.firstDay) % 7, Locale.ShortFormat).slice(0, 2)
                color: Theme.islandFaint
                font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold; letterSpacing: 0.4 }
            }
        }
    }
    // six weeks, so the island's height never jumps between months
    IslandPart {
        id: grid
        shown: v.shown; order: 3
        x: v.pad; y: head.y + 62; width: v.cell * 7; height: v.rowH * 6
        Repeater {
            model: 42
            Item {
                id: day
                required property int index
                readonly property date d: v.cal.addDays(v.start, index)
                readonly property bool inMonth: d.getMonth() === v.cal.month.getMonth()
                readonly property bool today: v.cal.sameDay(d, Sys.now)
                readonly property bool picked: v.cal.sameDay(d, v.cal.selected)
                readonly property bool marked: { v.cal.holidays; v.cal.c.holidays; v.cal.c.observances; return v.cal.eventsOn(d).some(e => e.kind !== "moon") }
                x: (index % 7) * v.cell; y: Math.floor(index / 7) * v.rowH
                width: v.cell; height: v.rowH
                Rectangle {
                    anchors.centerIn: parent
                    width: 30; height: 30; radius: 15
                    color: day.today ? Theme.islandAccent : day.picked ? Theme.islandFillStrong : dayArea.containsMouse ? Theme.islandFill : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }
                Text {
                    anchors.centerIn: parent
                    text: day.d.getDate()
                    color: day.today ? Theme.islandAccentText : !day.inMonth ? Qt.rgba(0.96, 0.96, 0.97, 0.22) : Theme.islandInk
                    font { family: Theme.font; pixelSize: 13; weight: day.today ? Font.DemiBold : Font.Normal; features: { "tnum": 1 } }
                }
                Rectangle {   // a holiday or observance that day
                    visible: day.marked && !day.today
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
                    width: 4; height: 4; radius: 2
                    color: Theme.islandAccent
                }
                MouseArea { id: dayArea; anchors.fill: parent; hoverEnabled: true; onClicked: v.cal.selected = day.d }
            }
        }
    }
    // the chosen day: its holidays and observances, else where it sits in the year
    IslandPart {
        shown: v.shown; order: 4
        x: v.pad; y: grid.y + grid.height + 12; width: v.width - v.pad * 2; height: 20
        Rectangle { width: parent.width; height: 1; y: -6; color: Theme.islandFill }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            elide: Text.ElideRight
            readonly property date d: v.cal.selected
            readonly property int ofYear: v.cal.daysBetween(new Date(d.getFullYear(), 0, 1), d) + 1
            text: (v.cal.sameDay(d, Sys.now) ? "Today" : Qt.formatDate(d, "ddd d MMM")) + "  ·  "
                  + (v.dayEvents.length ? v.dayEvents.map(e => e.title).join(", ") : "Week " + v.cal.weekOf(d) + ", day " + ofYear)
            color: Theme.islandDim
            font { family: Theme.font; pixelSize: 12 }
        }
    }
}
