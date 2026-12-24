import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "WeatherSums.js" as Sums

// The forecast, host-agnostic (the island grows it out of the pill of the weather item and scrolls it when it is taller
// than the surface). The sky over the place is the head and the panel is the land under it; then what comes next as a
// sentence with the hours in one chart, the chosen readings, and the days as columns. Looking at another place here is
// not saved; Settings > Weather sets the places and the default (the first).
//
//   Belgrade, Serbia          . · ☀ · .        <- WeatherSky, edge to edge
//   21°                    .             .
//   Clear, feels like 20°  ‿‿‿‿‿‿‿‿‿‿‿‿‿‿‿
//   High 24°  Low 12°    06:10        19:42
//   (Belgrade) (Berlin)
//   Rain from 17:00                            <- the hour under the pointer, while there is one
//   …hours…  readings  …days…
//   ↻ Updated 14:05            ⚙ Weather settings
Item {
    id: v
    // rain in the second accent when it is a cool colour; a warm one (Monolith's orange) reads as an alarm, so then the "ok" colour
    readonly property color rain: Theme.accent2.hslHue > 0.15 && Theme.accent2.hslHue < 0.85 ? Theme.accent2 : Theme.success
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // an action asks the surface to go (the foot, Add a place)

    readonly property var f: Weather.view
    readonly property var today: f?.days[0] ?? null
    readonly property var place: Weather.places[Math.min(Weather.viewIndex, Weather.places.length - 1)] ?? null
    readonly property var details: Array.from(Weather.c.details ?? [])
    readonly property var light: Sums.light(f ? f.now || Qt.formatTime(Weather.updated, "HH:mm") : Qt.formatTime(new Date(), "HH:mm"),
                                            today?.sunrise ?? "07:00", today?.sunset ?? "19:00", f?.isDay ?? true)
    readonly property int pad: Theme.spaceL

    implicitWidth: Theme.panelWide
    implicitHeight: col.implicitHeight + Theme.spaceS

    function key(event) { return false }   // nothing to walk: the pills take Tab

    function reading(id) {
        return id === "humidity" ? ["Humidity", f.humidity + "%"]
             : id === "wind" ? ["Wind", Math.round(f.wind) + " " + Weather.windUnit]
             : id === "uv" ? ["UV index", today ? Math.round(today.uv) : "–"]
             : id === "rain" ? ["Rain today", today ? today.rain + "%" : "–"] : null   // "feels" and "sun" are in the sky
    }

    ColumnLayout {
        id: col
        width: parent.width
        spacing: Theme.spaceM - 2   // ten days and the hours fit Theme.panelMaxHeight

        // ---- the sky, the temperature, and on the land the day's range and the sun's (or moon's) times ----------
        PanelPart {
            shown: v.shown; order: 0
            Item {
                width: parent.width
                height: sky.height + land.height
                WeatherSky {
                    id: sky
                    width: parent.width
                    height: hero.implicitHeight + Theme.spaceM + Theme.spaceXl
                    code: v.f?.code ?? -1
                    night: !v.light.day
                    at: v.light.at
                    phase: Sums.moonPhase(Weather.updated.getTime() || Date.now())
                    south: (v.place?.latitude ?? 0) < 0
                    run: v.shown
                }
                Column {
                    id: hero
                    anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: v.pad; rightMargin: v.pad; topMargin: Theme.spaceM }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: !Weather.hasPlace ? "No place yet"
                            : [v.place?.name, v.place?.region].filter((x, i, a) => x && a.indexOf(x) === i).join(", ")   // Berlin, not "Berlin, Berlin"
                        color: Theme.onImage
                        font { family: Theme.font; pixelSize: Theme.fontTitle; weight: Font.DemiBold }
                    }
                    Text {
                        text: v.f ? Math.round(v.f.temperature) + "°" : "–"
                        color: Theme.onImage
                        font { family: Theme.displayFont; pixelSize: Math.round(Theme.fontHero * 1.4); weight: Theme.displayWeight; features: { "tnum": 1 } }
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: !Weather.hasPlace ? "Add a city to see its forecast"
                            : v.f ? Weather.conditionOf(v.f.code) + (v.details.includes("feels") ? ", feels like " + Math.round(v.f.feelsLike) + "°" : "")
                            : Weather.loading ? "Loading the forecast…" : "Couldn't load the forecast"
                        color: Theme.onImage
                        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium }
                    }
                }
                Item {
                    id: land
                    anchors { top: sky.bottom; left: parent.left; right: parent.right }
                    height: v.today ? range.implicitHeight : 0
                    Rectangle {   // the hill's solid ground fades into the panel's, which lets a little of the desktop through
                        width: parent.width; height: parent.height + Theme.spaceXl
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.alpha(Theme.islandGround, 1) }
                            GradientStop { position: 1; color: Qt.alpha(Theme.islandGround, 0) }
                        }
                    }
                    Text {
                        id: range
                        x: v.pad
                        text: v.today ? "High " + Math.round(v.today.max) + "°   Low " + Math.round(v.today.min) + "°" : ""
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium; features: { "tnum": 1 } }
                    }
                    Repeater {   // under the feet of the arc: by day the sun rises left and sets right, by night the other way
                        model: v.details.includes("sun") && v.today?.sunrise ? (v.light.day ? ["sunrise", "sunset"] : ["sunset", "sunrise"]) : []
                        Text {
                            required property string modelData
                            required property int index
                            x: Math.min((index ? sky.setX : sky.riseX) - width / 2, land.width - width - Theme.spaceM)
                            anchors.baseline: range.baseline
                            text: v.today?.[modelData] ?? ""
                            color: Theme.subtext
                            Accessible.name: (modelData === "sunrise" ? "Sunrise " : "Sunset ") + text
                            font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
                        }
                    }
                }
            }
        }

        // ---- the places to look at; with no place, adding one -----------------------------------------------------
        PanelPart {
            visible: !Weather.hasPlace || Weather.places.length > 1
            shown: v.shown; order: 1
            Flow {
                x: v.pad
                width: parent.width - v.pad * 2
                spacing: Theme.spaceS
                PillButton {
                    visible: !Weather.hasPlace
                    text: "Add a place"
                    primary: true
                    onClicked: { SettingsApp.show("weather"); v.close() }
                }
                Repeater {
                    model: Weather.places.length > 1 ? Weather.places : []
                    PillButton {
                        required property var modelData
                        required property int index
                        text: modelData.name
                        primary: index === Weather.viewIndex
                        onClicked: Weather.viewIndex = index
                    }
                }
            }
        }

        // ---- the hours: a sentence, and all of them in one chart ---------------------------------------------------
        PanelPart {
            visible: chart.n > 1
            shown: v.shown; order: 2
            Column {
                x: v.pad
                width: parent.width - v.pad * 2
                spacing: Theme.spaceS
                Text {
                    readonly property var h: chart.hs[chart.over] ?? null
                    width: parent.width
                    elide: Text.ElideRight
                    text: h ? h.time + "  " + Math.round(h.temp) + "°, " + Weather.conditionOf(h.code).toLowerCase() + ", " + h.rain + "% chance of rain"
                        : v.f ? Sums.outlook(v.f.code, v.f.hours, Weather.conditionOf) : ""
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontTitle; weight: Font.DemiBold; features: { "tnum": 1 } }
                }
                Item {
                    id: chart
                    readonly property var hs: v.f ? v.f.hours : []
                    readonly property int n: hs.length
                    readonly property real slot: width / Math.max(1, n)
                    readonly property int step: Math.ceil(n / 8)      // a label for every step-th hour
                    readonly property int over: hover.hovered && n ? Math.max(0, Math.min(n - 1, Math.floor(hover.point.position.x / slot))) : -1
                    readonly property real lo: n ? Math.min(...hs.map(h => h.temp)) : 0
                    readonly property real hi: n ? Math.max(...hs.map(h => h.temp)) : 0
                    readonly property real peak: Theme.iconSmall + Theme.spaceXs * 2 + Theme.fontLabel
                    readonly property real base: peak + Theme.fontLabel * 3
                    function xOf(i) { return (i + 0.5) * slot }
                    function yOf(t) { return peak + (hi - t) / Math.max(4, hi - lo) * (base - peak) * 0.6 }   // under 4 degrees apart is nearly flat
                    readonly property string line: {
                        if (!n) return "M0 0"
                        let d = "M0 " + yOf(hs[0].temp) + "L" + xOf(0) + " " + yOf(hs[0].temp)
                        for (let i = 1; i < n; i++) {
                            const m = (xOf(i - 1) + xOf(i)) / 2, y = yOf(hs[i].temp)
                            d += "C" + m + " " + yOf(hs[i - 1].temp) + " " + m + " " + y + " " + xOf(i) + " " + y
                        }
                        return d + "H" + width
                    }
                    width: parent.width
                    height: base + Theme.spaceXs + Theme.fontCaption + 2
                    HoverHandler { id: hover }

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: "transparent"
                            fillGradient: LinearGradient {
                                y1: chart.peak; y2: chart.base
                                GradientStop { position: 0; color: Qt.alpha(Theme.accent, 0.28) }
                                GradientStop { position: 1; color: Qt.alpha(Theme.accent, 0.02) }
                            }
                            PathSvg { path: chart.line + "V" + chart.base + "H0Z" }
                        }
                    }
                    Repeater {   // the chance of rain, from the ground up
                        model: chart.hs
                        Rectangle {
                            required property var modelData
                            required property int index
                            visible: modelData.rain >= 5
                            width: Math.max(2, Math.min(12, chart.slot - 3))
                            height: modelData.rain / 100 * (chart.base - chart.peak)
                            x: chart.xOf(index) - width / 2; y: chart.base - height
                            radius: Math.min(Theme.radiusSmall, 2)
                            color: Qt.alpha(v.rain, chart.over === index ? 0.9 : 0.5)
                        }
                    }
                    Rectangle { y: chart.base; width: parent.width; height: 1; color: Theme.stroke }
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: Theme.accent; strokeWidth: 2
                            fillColor: "transparent"
                            PathSvg { path: chart.line }
                        }
                    }
                    Repeater {
                        model: chart.hs.filter((h, i) => i % chart.step === 0)
                        Item {
                            id: mark
                            required property var modelData
                            required property int index
                            x: Math.max(0, Math.min(chart.width - width, chart.xOf(index * chart.step) - width / 2))
                            width: Theme.spaceXl + Theme.spaceM
                            height: chart.height
                            opacity: chart.over >= 0 && chart.over !== index * chart.step ? 0.5 : 1
                            SkyIcon { anchors.horizontalCenter: parent.horizontalCenter; code: mark.modelData.code; day: mark.modelData.day }
                            Figure { y: chart.yOf(mark.modelData.temp) - height - Theme.spaceXs; text: Math.round(mark.modelData.temp) + "°" }
                            Figure { anchors.bottom: parent.bottom; text: mark.index === 0 ? "Now" : mark.modelData.time.slice(0, 2); color: Theme.subtext; font.pixelSize: Theme.fontCaption; font.weight: Font.Normal }
                        }
                    }
                    Rectangle {   // the hour under the pointer
                        visible: chart.over >= 0
                        x: chart.xOf(chart.over) - width / 2
                        y: visible ? chart.yOf(chart.hs[chart.over].temp) - height / 2 : 0
                        width: 10; height: 10; radius: 5
                        color: Theme.accent
                        border { width: 2; color: Theme.islandGround }
                    }
                }
            }
        }

        // ---- the chosen readings, in one line ----------------------------------------------------------------------
        PanelPart {
            visible: readings.count > 0
            shown: v.shown; order: 3
            Row {
                x: v.pad
                width: parent.width - v.pad * 2
                Repeater {
                    id: readings
                    model: v.f ? v.details.map(v.reading).filter(r => r) : []
                    Column {
                        required property var modelData
                        width: parent.width / readings.count
                        Text { width: parent.width; elide: Text.ElideRight; text: modelData[1]; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold; features: { "tnum": 1 } } }
                        Text { width: parent.width; elide: Text.ElideRight; text: modelData[0]; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                    }
                }
            }
        }

        // ---- the days: a column each, its bar standing where the day's temperatures lie in the whole range ----------
        PanelPart {
            visible: days.n > 0
            shown: v.shown; order: 4
            Row {
                id: days
                readonly property var ds: v.f ? v.f.days.slice(0, Weather.c.days) : []
                readonly property int n: ds.length
                readonly property real lo: n ? Math.min(...ds.map(d => d.min)) : 0
                readonly property real hi: n ? Math.max(...ds.map(d => d.max)) : 0
                readonly property real span: Math.max(1, hi - lo)
                readonly property bool anyRain: ds.some(d => d.rain >= 20)
                readonly property real room: Theme.rowHeight + Theme.spaceXs   // the bars' share of the height
                x: Theme.spaceS
                width: parent.width - Theme.spaceS * 2
                Repeater {
                    model: days.ds
                    Column {
                        id: day
                        required property var modelData
                        required property int index
                        width: days.width / days.n
                        spacing: Theme.spaceXs
                        Accessible.name: Qt.locale("en_GB").toString(modelData.date, "dddd") + ": " + Weather.conditionOf(modelData.code) + ", high "
                            + Math.round(modelData.max) + "°, low " + Math.round(modelData.min) + "°, " + modelData.rain + "% chance of rain"
                        Figure {
                            text: Qt.locale("en_GB").toString(day.modelData.date, "ddd").slice(0, days.n > 10 ? 2 : 3)
                            color: day.index === 0 ? Theme.accent : Theme.subtext
                            font { pixelSize: Theme.fontCaption; weight: day.index === 0 ? Font.DemiBold : Font.Medium }
                        }
                        SkyIcon { anchors.horizontalCenter: parent.horizontalCenter; code: day.modelData.code }
                        Item {
                            width: parent.width
                            height: days.room + Theme.fontLabel * 2 + Theme.spaceM
                            Rectangle {
                                id: bar
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: Theme.fontLabel + Theme.spaceS - 2 + (days.hi - day.modelData.max) / days.span * days.room
                                width: 6; radius: Theme.radius === 0 ? 0 : 3
                                height: Math.max(width, (day.modelData.max - day.modelData.min) / days.span * days.room)
                                gradient: Gradient {
                                    GradientStop { position: 0; color: Theme.accent }
                                    GradientStop { position: 1; color: Theme.accent2 }
                                }
                            }
                            Figure { anchors { bottom: bar.top; bottomMargin: 2 } text: Math.round(day.modelData.max) + "°" }
                            Figure { anchors { top: bar.bottom; topMargin: 2 } text: Math.round(day.modelData.min) + "°"; color: Theme.subtext }
                        }
                        Figure {
                            visible: days.anyRain
                            text: day.modelData.rain >= 20 ? day.modelData.rain + (days.n > 10 ? "" : "%") : " "
                            color: v.rain
                            font { pixelSize: Theme.fontCaption; weight: Font.DemiBold }
                        }
                    }
                }
            }
        }

        // ---- how fresh the data is (press it to update), who it comes from, and the settings -------------------------
        PanelPart {
            shown: v.shown; order: 5
            RowLayout {
                x: v.pad - Theme.spaceS
                width: parent.width - x - v.pad
                Rectangle {
                    id: fresh
                    visible: Weather.hasPlace
                    implicitWidth: freshRow.implicitWidth + Theme.spaceS * 2
                    implicitHeight: Math.max(freshRow.implicitHeight + Theme.spaceXs, Theme.hit)
                    radius: Theme.radiusSmall
                    color: freshArea.containsMouse ? Theme.fillHover : "transparent"
                    activeFocusOnTab: true
                    Keys.onSpacePressed: Weather.refresh()
                    Keys.onReturnPressed: Weather.refresh()
                    FocusRing {}
                    Accessible.role: Accessible.Button
                    Accessible.name: "Update the forecast"
                    Accessible.focusable: true
                    Accessible.onPressAction: Weather.refresh()
                    Row {
                        id: freshRow
                        anchors.centerIn: parent
                        spacing: Theme.spaceS
                        Text {
                            id: turning
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\u{F0450}"
                            color: Theme.subtext
                            font { family: Theme.iconFont; pixelSize: Theme.glyph }
                            RotationAnimation on rotation { running: v.shown && Weather.loading && Theme.moves; from: 0; to: 360; duration: Theme.pulse * 2; loops: Animation.Infinite; onStopped: turning.rotation = 0 }
                        }
                        Column {
                            Text {
                                text: Weather.loading ? "Updating…" : !v.f ? "Try again" : (Weather.stale ? "Offline, from " : "Updated ") + Qt.formatTime(Weather.updated, "HH:mm")
                                color: Weather.stale && !Weather.loading ? Theme.warning : Theme.subtext
                                font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.Medium }
                            }
                            Text { text: "Data: Open-Meteo"; color: Theme.muted; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                        }
                    }
                    MouseArea { id: freshArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Weather.refresh() }
                }
                PanelFoot { page: "weather"; label: "Weather settings"; onActivated: v.close() }
            }
        }
    }

    // a centred figure of a column
    component Figure: Text {
        anchors.horizontalCenter: parent.horizontalCenter
        color: Theme.text
        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium; features: { "tnum": 1 } }
    }
    component SkyIcon: BarIcon {
        property int code
        property bool day: true
        size: Theme.iconSmall + 2
        kind: Weather.iconOf(code, day)
        tone: Theme.text
        mark: ["rain", "snow"].includes(kind) ? v.rain : Theme.warning
    }
}
