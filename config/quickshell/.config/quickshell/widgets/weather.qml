import QtQuick
import qs
import "../WeatherSums.js" as Sums

// Weather: the sky over your first place, drawn, with the temperature on it; under it the day's range (small), the next
// hours (medium), and the next days as well (large).
WidgetBody {
    id: b
    readonly property var f: Weather.forecasts[0] ?? null
    readonly property var day: f?.days[0] ?? null
    readonly property var light: Sums.light(f?.now, day?.sunrise, day?.sunset, Weather.isDay)
    // rain in the second accent when it is a cool colour, as in the Weather panel
    readonly property color rain: Theme.accent2.hslHue > 0.15 && Theme.accent2.hslHue < 0.85 ? Theme.accent2 : Theme.success
    opens: Weather.hasPlace ? "Open the forecast" : "Choose your city"
    function go() { const place = Weather.hasPlace; Widgets.close(); if (place) Weather.show(0); else SettingsApp.show("weather") }
    onLiveChanged: { ask(live); if (live && Date.now() - Weather.updated.getTime() > 10 * 60 * 1000) Weather.refresh() }

    Column {
        visible: !Weather.ready
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: b.pad }
        WidgetLabel { width: parent.width; look: "title"; text: Weather.hasPlace ? "No forecast yet" : "Where are you?"; wrapMode: Text.Wrap }
        WidgetLabel { width: parent.width; look: "caption"; text: Weather.hasPlace ? "It loads once there is internet." : "Click to choose your city."; wrapMode: Text.Wrap }
    }
    WeatherSky {
        id: sky
        visible: Weather.ready
        width: parent.width
        height: Math.round(b.wide && !b.tall ? b.height * 0.54 : b.tall ? b.height * 0.3 : b.height * 0.66)
        code: Weather.code
        night: !b.light.day
        at: b.light.at
        phase: Sums.moonPhase(Date.now())
        south: (Weather.places[0]?.latitude ?? 0) < 0
        run: b.live && Theme.moves
    }
    Column {
        visible: Weather.ready
        anchors { left: parent.left; leftMargin: b.pad; top: parent.top; topMargin: Theme.spaceS }
        width: sky.width * (b.wide ? 0.5 : 1) - b.pad * 1.5
        WidgetLabel { width: parent.width; text: Weather.city; color: Theme.onImage; font.weight: Font.DemiBold }
        WidgetLabel { look: "figure"; text: Math.round(Weather.temperature) + "°"; color: Theme.onImage; font.pixelSize: Theme.fontDisplay + 6 }
    }
    Column {   // small: what it is, and the range
        visible: Weather.ready && !b.wide
        anchors { left: parent.left; right: parent.right; top: sky.bottom; leftMargin: b.pad; rightMargin: Theme.spaceS; topMargin: Theme.spaceXs }
        WidgetLabel { width: parent.width; text: Weather.condition }
        WidgetLabel { look: "caption"; text: b.day ? "High " + Math.round(b.day.max) + "°, low " + Math.round(b.day.min) + "°" : "" }
    }
    Row {
        id: hours
        visible: Weather.ready && b.wide
        anchors { left: parent.left; right: parent.right; top: sky.bottom; leftMargin: Theme.spaceS; rightMargin: Theme.spaceS }
        height: b.tall ? Math.round(b.height * 0.22) : b.height - sky.height
        Repeater {
            model: b.wide ? (b.f?.hours ?? []).slice(0, 6) : []
            Column {
                id: hour
                required property var modelData
                required property int index
                width: hours.width / 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                WidgetLabel { anchors.horizontalCenter: parent.horizontalCenter; look: "caption"; text: hour.index === 0 ? "Now" : hour.modelData.time.slice(0, 2); color: hour.modelData.rain >= 40 ? b.rain : Theme.subtext }
                BarIcon { anchors.horizontalCenter: parent.horizontalCenter; size: Theme.glyphL; kind: Weather.iconOf(hour.modelData.code, hour.modelData.day); tone: Theme.text; mark: ["rain", "snow"].includes(kind) ? b.rain : Theme.warning }
                WidgetLabel { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(hour.modelData.temp) + "°"; font.weight: Font.DemiBold }
            }
        }
    }
    Column {
        id: days
        visible: Weather.ready && b.tall
        anchors { left: parent.left; right: parent.right; top: hours.bottom; bottom: parent.bottom; leftMargin: b.pad; rightMargin: b.pad; bottomMargin: Theme.spaceS }
        readonly property var list: b.tall ? (b.f?.days ?? []).slice(0, 5) : []
        readonly property real low: Math.min(...list.map(d => d.min))
        readonly property real high: Math.max(...list.map(d => d.max))
        Repeater {
            model: days.list
            Item {
                id: row
                required property var modelData
                required property int index
                width: days.width; height: days.height / Math.max(5, days.list.length)
                WidgetLabel { id: name; anchors.verticalCenter: parent.verticalCenter; width: Theme.spaceXl * 2; text: row.index === 0 ? "Today" : Qt.formatDate(row.modelData.date, "ddd") }
                BarIcon { id: icon; anchors { left: name.right; verticalCenter: parent.verticalCenter } size: Theme.glyphL; kind: Weather.iconOf(row.modelData.code, true); tone: Theme.text; mark: ["rain", "snow"].includes(kind) ? b.rain : Theme.warning }
                WidgetLabel { id: min; anchors { left: icon.right; leftMargin: Theme.spaceM; verticalCenter: parent.verticalCenter } width: Theme.spaceXl + 6; horizontalAlignment: Text.AlignRight; color: Theme.subtext; text: Math.round(row.modelData.min) + "°" }
                WidgetLabel { id: max; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Theme.spaceXl + 6; horizontalAlignment: Text.AlignRight; text: Math.round(row.modelData.max) + "°" }
                Rectangle {   // the day's range within the range of all of them
                    id: track
                    readonly property real part: width / Math.max(1, days.high - days.low)
                    anchors { left: min.right; right: max.left; leftMargin: Theme.spaceS; rightMargin: Theme.spaceXs; verticalCenter: parent.verticalCenter }
                    height: 5; radius: Theme.radius === 0 ? 0 : 2.5; color: Theme.fill
                    Rectangle { x: (row.modelData.min - days.low) * track.part; width: Math.max(5, (row.modelData.max - row.modelData.min) * track.part); height: parent.height; radius: parent.radius; color: Theme.warning }
                }
            }
        }
    }
}
