import QtQuick

// The island's clock and calendar: today, the month grid (Calendar.qml's month, holidays, observances and moon
// phases: real sources only), and what the chosen day holds. Personal calendars have no source yet: the footer
// says so instead of showing anything made up. The big time is not drawn here: Island.qml grows the collapsed
// pill's time into `timeSlot`, and parks the media cover in `artChip`.
Item {
    id: v
    property bool shown: false
    readonly property Item timeSlot: time
    readonly property Item artChip: chip
    readonly property int pad: Theme.islandPad + 2
    readonly property var cal: Calendar
    readonly property int firstDay: cal.c.firstDay === "sunday" ? 0 : 1
    readonly property real cell: (width - pad * 2) / 7
    readonly property int rowH: 32
    readonly property date start: {   // the first cell: the week's first day on or before the 1st
        const m = cal.month, first = new Date(m.getFullYear(), m.getMonth(), 1)
        return cal.addDays(first, -((first.getDay() - firstDay + 7) % 7))
    }
    readonly property var dayEvents: { cal.holidays; cal.c.holidays; cal.c.observances; cal.c.moon; return cal.eventsOn(cal.selected) }
    readonly property int bigTime: 46   // the time's size here, px (Island.qml scales the collapsed figures to it)

    implicitWidth: Theme.panelWidth
    implicitHeight: foot.y + foot.height + pad - 2

    onShownChanged: if (shown) cal.goToday()

    Item { id: time; x: v.pad - 2; y: v.pad - 8; width: 140; height: 56 }
    Item { id: chip; x: v.width - v.pad - 26; y: v.pad; width: 26; height: 26 }

    IslandPart {
        shown: v.shown; order: 0
        x: v.pad; y: v.pad + 50; width: v.width - v.pad * 2; height: 18
        Text {
            id: weekday
            text: Qt.formatDate(Sys.now, "dddd")
            color: Theme.islandInk
            font { family: Theme.font; pixelSize: Theme.islandBody; weight: Font.DemiBold }
        }
        Text {
            anchors { left: weekday.right; leftMargin: 6; baseline: weekday.baseline }
            text: Qt.formatDate(Sys.now, "d MMMM yyyy")
            color: Theme.islandDim
            font { family: Theme.font; pixelSize: Theme.islandBody }
        }
    }
    // a hairline between today and the month
    IslandPart {
        shown: v.shown; order: 1
        x: v.pad; y: v.pad + 80; width: v.width - v.pad * 2; height: 1
        Rectangle { anchors.fill: parent; color: Theme.islandFill }
    }
    // the month and its arrows
    IslandPart {
        id: head
        shown: v.shown; order: 1
        x: v.pad; y: v.pad + 90; width: v.width - v.pad * 2; height: 28
        Text {
            id: monthName
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDate(v.cal.month, "MMMM")
            color: Theme.islandInk
            font { family: Theme.font; pixelSize: Theme.islandEmph; weight: Font.DemiBold }
        }
        Text {
            anchors { left: monthName.right; leftMargin: 5; baseline: monthName.baseline }
            text: Qt.formatDate(v.cal.month, "yyyy")
            color: Theme.islandFaint
            font { family: Theme.font; pixelSize: Theme.islandEmph }
        }
        Row {
            anchors { right: parent.right; rightMargin: -6; verticalCenter: parent.verticalCenter }
            spacing: 0
            Rectangle {
                // back to this month, only away from it
                visible: v.cal.month.getMonth() !== Sys.now.getMonth() || v.cal.month.getFullYear() !== Sys.now.getFullYear()
                anchors.verticalCenter: parent.verticalCenter
                width: todayText.implicitWidth + 18; height: 24; radius: 12
                color: todayArea.containsMouse ? Theme.islandFillStrong : Theme.islandFill
                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                Text { id: todayText; anchors.centerIn: parent; text: "Today"; color: Theme.islandAccent; font { family: Theme.font; pixelSize: Theme.islandLabel; weight: Font.DemiBold } }
                Accessible.role: Accessible.Button
                Accessible.name: "Back to this month"
                Accessible.onPressAction: v.cal.goToday()
                MouseArea { id: todayArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: v.cal.goToday() }
            }
            IslandButton { size: 28; glyphSize: Theme.glyph; glyph: "\u{F0141}"; label: "Previous month"; onClicked: v.cal.shift(-1) }
            IslandButton { size: 28; glyphSize: Theme.glyph; glyph: "\u{F0142}"; label: "Next month"; onClicked: v.cal.shift(1) }
        }
    }
    // weekday initials
    IslandPart {
        shown: v.shown; order: 2
        x: v.pad; y: head.y + 36; width: v.cell * 7; height: 14
        Repeater {
            model: 7
            Text {
                required property int index
                readonly property int dow: (index + v.firstDay) % 7
                x: index * v.cell; width: v.cell
                horizontalAlignment: Text.AlignHCenter
                text: v.cal.locale.dayName(dow, Locale.ShortFormat).slice(0, 1)
                color: dow === 0 || dow === 6 ? Theme.islandFaint : Theme.islandDim
                font { family: Theme.font; pixelSize: Theme.islandSmall; weight: Font.DemiBold }
            }
        }
    }
    // six weeks, so the island's height never jumps between months
    IslandPart {
        id: grid
        shown: v.shown; order: 3
        x: v.pad; y: head.y + 56; width: v.cell * 7; height: v.rowH * 6
        Repeater {
            model: 42
            Item {
                id: day
                required property int index
                readonly property date d: v.cal.addDays(v.start, index)
                readonly property bool inMonth: d.getMonth() === v.cal.month.getMonth()
                readonly property bool today: v.cal.sameDay(d, Sys.now)
                readonly property bool picked: v.cal.sameDay(d, v.cal.selected)
                readonly property bool weekend: d.getDay() === 0 || d.getDay() === 6
                readonly property bool marked: { v.cal.holidays; v.cal.c.holidays; v.cal.c.observances; return v.cal.eventsOn(d).some(e => e.kind !== "moon") }
                x: (index % 7) * v.cell; y: Math.floor(index / 7) * v.rowH
                width: v.cell; height: v.rowH
                Rectangle {
                    anchors.centerIn: parent
                    width: 28; height: 28; radius: 14
                    color: day.today ? Theme.islandAccent : day.picked ? Theme.islandFillStrong : dayArea.containsMouse ? Theme.islandFill : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }
                Text {
                    anchors.centerIn: parent
                    text: day.d.getDate()
                    color: day.today ? Theme.islandAccentText : !day.inMonth ? Qt.alpha(Theme.islandInk, 0.2) : day.weekend ? Theme.islandDim : Theme.islandInk
                    font { family: Theme.font; pixelSize: Theme.islandBody; weight: day.today ? Font.Bold : Font.Normal; features: { "tnum": 1 } }
                }
                Rectangle {   // a holiday or observance that day
                    visible: day.marked && !day.today
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
                    width: 3; height: 3; radius: 1.5
                    color: day.inMonth ? Theme.islandAccent : Qt.alpha(Theme.islandAccent, 0.4)
                }
                Accessible.role: Accessible.Button
                Accessible.name: Qt.formatDate(day.d, "dddd d MMMM yyyy")
                Accessible.onPressAction: v.cal.selected = day.d
                MouseArea { id: dayArea; anchors.fill: parent; hoverEnabled: true; onClicked: v.cal.selected = day.d }
            }
        }
    }
    // the chosen day: its holidays and observances, else where it sits in the year; personal events: not yet
    IslandPart {
        id: foot
        shown: v.shown; order: 4
        x: v.pad; y: grid.y + grid.height + 10; width: v.width - v.pad * 2; height: 46
        Rectangle { width: parent.width; height: 1; color: Theme.islandFill }
        Text {
            id: dayLine
            y: 12
            width: parent.width
            elide: Text.ElideRight
            readonly property date d: v.cal.selected
            readonly property int ofYear: v.cal.daysBetween(new Date(d.getFullYear(), 0, 1), d) + 1
            readonly property int yearLen: v.cal.daysBetween(new Date(d.getFullYear(), 0, 1), new Date(d.getFullYear() + 1, 0, 1))
            textFormat: Text.StyledText
            text: "<b>" + (v.cal.sameDay(d, Sys.now) ? "Today" : Qt.formatDate(d, "ddd d MMM")) + "</b>   "
                  + (v.dayEvents.length ? v.dayEvents.map(e => e.title).join(", ")
                                        : "Week " + v.cal.weekOf(d) + "  ·  Day " + ofYear + " of " + yearLen)
            color: Theme.islandDim
            font { family: Theme.font; pixelSize: Theme.islandLabel }
        }
        Text {
            anchors { top: dayLine.bottom; topMargin: 3 }
            text: "Personal calendars aren't supported yet"
            color: Theme.islandFaint
            font { family: Theme.font; pixelSize: Theme.islandSmall }
        }
    }
}
