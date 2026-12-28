import QtQuick
import QtQuick.Shapes
import qs
import "../WeatherSums.js" as Sums

// Weather: the sky over your first place fills the tile. One cell: the temperature. Wider: what it is and the range. A row
// more: the next hours. Large: the hours as a curve and the days ahead; taller still, the day's readings too.
WidgetBody {
    id: b
    readonly property var f: Weather.forecasts[0] ?? null
    readonly property var day: f?.days[0] ?? null
    readonly property var light: Sums.light(f?.now, day?.sunrise, day?.sunset, Weather.isDay)
    readonly property color ink: Theme.onImage
    readonly property color quiet: Qt.alpha(Theme.onImage, 0.74)
    readonly property int step: card.panel.unit + card.panel.gap
    full: Weather.ready
    opens: Weather.hasPlace ? "Open the forecast" : "Choose your city"
    function go() { const place = Weather.hasPlace; Widgets.close(); if (place) Weather.show(0); else SettingsApp.show("weather") }
    onLiveChanged: { ask(live); if (live && Date.now() - Weather.updated.getTime() > 10 * 60 * 1000) Weather.refresh() }

    Column {
        visible: !Weather.ready
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: b.pad }
        spacing: 2
        Text { text: "\u{F0595}"; color: b.tone; font { family: Theme.iconFont; pixelSize: Theme.iconLarge } }
        WidgetLabel { visible: !b.tiny; width: parent.width; look: "title"; text: Weather.hasPlace ? "No forecast yet" : "Where are you?" }
        WidgetLabel { visible: b.rows > 1; width: parent.width; look: "caption"; text: Weather.hasPlace ? "It loads once there is internet." : "Click to choose your city."; wrapMode: Text.Wrap }
    }
    // rain and snow fall for a while when the widget appears and under the pointer, then hang still: on the desktop it is
    // always there, and falling flakes redraw every screen all day
    HoverHandler { id: over }
    Timer { id: shower; running: b.live; interval: Theme.pulse * 10 }
    WeatherSky {
        anchors.fill: parent
        visible: Weather.ready
        land: false
        horizon: Math.min(b.height, b.step * (b.rows > 1 ? 1.25 : 1))
        code: Weather.code
        night: !b.light.day
        at: b.light.at
        phase: Sums.moonPhase(Date.now())
        south: (Weather.places[0]?.latitude ?? 0) < 0
        run: b.live && Theme.moves && (shower.running || over.hovered)
        bare: !b.wide
    }
    Item {
        id: now
        visible: Weather.ready
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad; topMargin: b.pad - 4 }
        height: b.rows === 1 ? parent.height - b.pad * 2 + 8 : b.cols === 2 ? parent.height - b.pad * 2 + 4 : b.step - b.pad
        WidgetLabel { id: city; width: parent.width * (b.wide ? 0.5 : 1); text: Weather.city; color: b.ink; font.weight: Font.DemiBold }
        WidgetLabel {
            id: big
            anchors { left: parent.left; top: city.bottom; topMargin: -2 }
            look: "figure"; color: b.ink
            text: Math.round(Weather.temperature) + "°"
            font.pixelSize: Math.round(b.card.panel.unit * (b.rows === 1 ? 0.42 : 0.52))
        }
        Column {   // beside the figure when wide, at the foot when square
            visible: !b.tiny
            anchors {
                left: b.cols === 2 && b.rows === 2 ? parent.left : big.right; leftMargin: b.cols === 2 && b.rows === 2 ? 0 : Theme.spaceM
                right: parent.right; bottom: b.cols === 2 && b.rows === 2 ? parent.bottom : big.bottom; bottomMargin: b.cols === 2 && b.rows === 2 ? 0 : Theme.spaceS
            }
            WidgetLabel { width: parent.width; text: Weather.condition; color: b.ink; font.weight: Font.Medium }
            WidgetLabel { width: parent.width; look: "caption"; color: b.quiet; text: b.day ? Math.round(b.day.max) + "° / " + Math.round(b.day.min) + "°" : "" }
        }
    }

    // ---- the next hours
    component Pane: Rectangle { radius: Theme.radiusLarge; color: Qt.rgba(0, 0, 0, 0.24) }
    Pane {
        id: hours
        visible: Weather.ready && b.wide && list.length > 0
        readonly property var list: b.wide ? (b.f?.hours ?? []).slice(0, b.tall ? 8 : 7) : []
        readonly property real low: Math.min(...list.map(h => h.temp))
        readonly property real high: Math.max(...list.map(h => h.temp))
        readonly property real cw: width / Math.max(1, list.length)
        readonly property real under: foot.y - Theme.spaceXs - 4                       // the curve's room, over the hour names
        function level(t) { return under - 4 - (high > low ? (t - low) / (high - low) : 0.5) * Theme.spaceXl }
        anchors { left: parent.left; right: parent.right; margins: Theme.spaceS }
        y: b.tall ? b.step + Theme.spaceXs : parent.height - height - Theme.spaceS
        height: b.tall ? Math.round(b.step * 1.2) : b.height - b.step - Theme.spaceXs
        Repeater {
            model: hours.list
            Item {
                id: hour
                required property var modelData
                required property int index
                x: index * hours.cw; width: hours.cw; height: hours.height
                readonly property bool wet: modelData.rain >= 30
                BarIcon { id: sign; anchors.horizontalCenter: parent.horizontalCenter; y: Theme.spaceS; size: Theme.glyphL; kind: Weather.iconOf(hour.modelData.code, hour.modelData.day); tone: b.ink; mark: ["rain", "snow"].includes(kind) ? Theme.hue(200) : Theme.warning }
                WidgetLabel { visible: b.tall; anchors.horizontalCenter: parent.horizontalCenter; y: hours.level(hour.modelData.temp) - height - 5; look: "caption"; color: b.ink; text: Math.round(hour.modelData.temp) + "°"; font.weight: Font.DemiBold }
                Rectangle { visible: b.tall; anchors.horizontalCenter: parent.horizontalCenter; y: hours.level(hour.modelData.temp) - 2.5; width: 5; height: 5; radius: 2.5; color: b.ink }
                WidgetLabel { visible: !b.tall; anchors { horizontalCenter: parent.horizontalCenter; top: sign.bottom; topMargin: 1 } color: b.ink; text: Math.round(hour.modelData.temp) + "°"; font.weight: Font.DemiBold }
                WidgetLabel { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.spaceXs + 1 } look: "caption"; color: hour.wet ? Theme.hue(200) : b.quiet; text: hour.wet ? hour.modelData.rain + "%" : hour.index === 0 ? "Now" : hour.modelData.time.slice(0, 2); font.weight: hour.wet ? Font.DemiBold : Font.Normal }
            }
        }
        WidgetLabel { id: foot; visible: false; y: parent.height - height - Theme.spaceXs - 1; look: "caption"; text: "0" }
        Shape {
            visible: b.tall
            anchors.fill: parent
            opacity: 0.5
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: b.ink; strokeWidth: 1.5; fillColor: "transparent"
                PathPolyline { path: hours.list.map((h, i) => Qt.point((i + 0.5) * hours.cw, hours.level(h.temp))) }
            }
        }
    }

    // ---- the days ahead
    Pane {
        id: days
        visible: Weather.ready && b.tall
        readonly property var list: b.tall ? (b.f?.days ?? []).slice(0, b.rows > 4 ? 7 : 4) : []
        readonly property real low: Math.min(...list.map(d => d.min))
        readonly property real high: Math.max(...list.map(d => d.max))
        anchors { left: parent.left; right: parent.right; top: hours.visible ? hours.bottom : now.bottom; bottom: more.visible ? more.top : parent.bottom; margins: Theme.spaceS }
        Repeater {
            model: days.list
            Item {
                id: row
                required property var modelData
                required property int index
                readonly property real rh: (days.height - Theme.spaceS) / Math.max(1, days.list.length)
                x: Theme.spaceM; y: Theme.spaceXs + index * rh; width: days.width - Theme.spaceM * 2; height: rh
                WidgetLabel { id: name; anchors.verticalCenter: parent.verticalCenter; width: Theme.spaceXl * 2; color: b.ink; text: row.index === 0 ? "Today" : Qt.formatDate(row.modelData.date, "ddd"); font.weight: Font.Medium }
                BarIcon { id: icon; anchors { left: name.right; verticalCenter: parent.verticalCenter } size: Theme.glyphL; kind: Weather.iconOf(row.modelData.code, true); tone: b.ink; mark: ["rain", "snow"].includes(kind) ? Theme.hue(200) : Theme.warning }
                WidgetLabel { id: rain; anchors { left: icon.right; leftMargin: Theme.spaceXs; verticalCenter: parent.verticalCenter } width: Theme.spaceXl + Theme.spaceL; look: "caption"; color: Theme.hue(200); text: row.modelData.rain >= 20 ? row.modelData.rain + "%" : "" }
                WidgetLabel { id: min; anchors { left: rain.right; verticalCenter: parent.verticalCenter } width: Theme.spaceXl + 6; horizontalAlignment: Text.AlignRight; color: b.quiet; text: Math.round(row.modelData.min) + "°" }
                WidgetLabel { id: max; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Theme.spaceXl + 6; horizontalAlignment: Text.AlignRight; color: b.ink; text: Math.round(row.modelData.max) + "°"; font.weight: Font.DemiBold }
                Rectangle {   // the day's range within the range of all of them, from cool to warm
                    id: track
                    readonly property real part: width / Math.max(1, days.high - days.low)
                    anchors { left: min.right; right: max.left; leftMargin: Theme.spaceS; rightMargin: Theme.spaceXs; verticalCenter: parent.verticalCenter }
                    height: 6; radius: Theme.radius === 0 ? 0 : 3; color: Qt.alpha(b.ink, 0.14)
                    Item {
                        x: (row.modelData.min - days.low) * track.part * b.wake; width: Math.max(6, (row.modelData.max - row.modelData.min) * track.part * b.wake); height: parent.height
                        Rectangle { anchors.fill: parent; radius: track.radius; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.hue(190) } GradientStop { position: 1; color: Theme.hue(38) } } }
                    }
                }
            }
        }
    }

    // ---- the day's readings
    Grid {
        id: more
        visible: Weather.ready && b.rows > 4
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.spaceS }
        columns: 3; spacing: Theme.spaceS - 2
        Repeater {
            model: !more.visible || !b.day ? [] : [["\u{F050F}", "Feels like", Math.round(b.f.feelsLike) + "°"], ["\u{F059D}", "Wind", Math.round(b.f.wind) + " " + Weather.windUnit], ["\u{F058E}", "Humidity", b.f.humidity + "%"],
                                                   ["\u{F0599}", "UV index", Math.round(b.day.uv)], ["\u{F059C}", "Sunrise", b.day.sunrise], ["\u{F059B}", "Sunset", b.day.sunset]]
            Pane {
                id: fact
                required property var modelData
                width: (more.width - more.spacing * 2) / 3; height: Math.round(b.step * 0.52)
                Text { id: mark; anchors { left: parent.left; leftMargin: Theme.spaceS; verticalCenter: parent.verticalCenter } text: fact.modelData[0]; color: b.quiet; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
                Column {
                    anchors { left: mark.right; leftMargin: Theme.spaceS; right: parent.right; verticalCenter: parent.verticalCenter }
                    WidgetLabel { width: parent.width; look: "caption"; color: b.quiet; text: fact.modelData[1] }
                    WidgetLabel { width: parent.width; color: b.ink; text: fact.modelData[2]; font.weight: Font.DemiBold }
                }
            }
        }
    }
}
