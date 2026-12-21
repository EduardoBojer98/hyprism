import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

// The forecast, host-agnostic (Weather.qml puts it in a popup; a pill or the island can show it the same way),
// built like IslandNotifications: the temperature and place, a row of pills, a hairline, then Now, Hours and Days
// (scrolling once taller than the surface), and a link to the Weather settings. Looking at another place here is
// not saved; Settings > Weather sets the places and the default (the first).
//
//   21°  Belgrade, Serbia            (Refresh) (Belgrade) (Berlin)
//        Clear · H 24°  L 12°        ───────────────────────────
//   Now / Hours / Days …                        ⚙ Weather settings
Item {
    id: v
    // rain in the second accent when it is a cool colour; a warm one (Monolith's orange) reads as an alarm, so then the "ok" colour
    readonly property color rain: Theme.accent2.hslHue > 0.15 && Theme.accent2.hslHue < 0.85 ? Theme.accent2 : Theme.success
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // an action asks the surface to go (the foot, Add a place)

    readonly property var f: Weather.view
    readonly property var place: Weather.places[Math.min(Weather.viewIndex, Weather.places.length - 1)] ?? null
    readonly property int hourW: Theme.spaceXl + Theme.spaceL
    readonly property int pad: Theme.spaceL
    readonly property real maxHeight: 540   // the surface's room: the sections scroll beyond it
    // what is not the scrolling list: the hero, the pills, the foot and the gaps between
    readonly property real chrome: pad * 2 + head.implicitHeight + actions.implicitHeight + foot.implicitHeight + col.spacing * 3

    implicitWidth: Theme.panelWide
    implicitHeight: Math.min(maxHeight, chrome + body.implicitHeight)

    function key(event) { return false }   // nothing to walk: the pills take Tab

    function tile(id) {
        const d = f.days[0]
        return id === "feels" ? ["\u{F050F}", "Feels like", Math.round(f.feelsLike) + "°"]
             : id === "humidity" ? ["\u{F058E}", "Humidity", f.humidity + "%"]
             : id === "wind" ? ["\u{F059D}", "Wind", Math.round(f.wind) + " " + Weather.windUnit]
             : id === "uv" ? ["\u{F0599}", "UV index", d ? Math.round(d.uv) : "–"]
             : id === "rain" ? ["\u{F0597}", "Rain", d ? d.rain + "%" : "–"]
             : id === "sun" ? ["\u{F059C}", "Sun", d ? d.sunrise + "–" + d.sunset : "–"] : null
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: v.pad }
        spacing: Theme.spaceM

        // ---- the temperature, the place, the condition ------------------------------------------------
        PanelPart {
            id: head
            shown: v.shown; order: 0
            PanelHead {
                width: parent.width
                big: v.f ? Math.round(v.f.temperature) + "°" : ""
                glyph: "\u{F0590}"
                figureColor: Weather.hasPlace ? Theme.accent : Theme.muted
                title: !Weather.hasPlace ? "No place yet"
                     : v.place ? [v.place.name, v.place.region].filter((x, i, a) => x && a.indexOf(x) === i).join(", ") : ""   // Berlin, not "Berlin, Berlin"
                // feels-like goes here only when it isn't one of the readings below
                sub: !Weather.hasPlace ? "Add a city to see its forecast"
                   : v.f ? [Weather.conditionOf(v.f.code),
                            Array.from(Config.weather.details ?? []).includes("feels") ? "" : "feels " + Math.round(v.f.feelsLike) + "°",
                            v.f.days.length ? "H " + Math.round(v.f.days[0].max) + "°  L " + Math.round(v.f.days[0].min) + "°" : ""].filter(x => x).join(" · ")
                   : Weather.loading ? "Loading the forecast…" : "Couldn't load the forecast"
                Text { visible: !!v.f; text: v.f ? Weather.glyphOf(v.f.code, v.f.isDay) : ""; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.iconLarge + 6 } }
            }
        }

        // ---- the pills: the places to look at, refresh; with no place, adding one -------------------------
        PanelPart {
            id: actions
            shown: v.shown; order: 1
            ColumnLayout {
                width: parent.width
                spacing: Theme.spaceM
                Flow {
                    Layout.fillWidth: true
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
                    PillButton { visible: Weather.hasPlace; text: Weather.loading ? "Updating…" : "Refresh"; enabled: !Weather.loading; onClicked: Weather.refresh() }
                }
                Rectangle { visible: Weather.hasPlace; Layout.fillWidth: true; implicitHeight: 1; color: Theme.stroke }
            }
        }

        // ---- the sections; scroll once they are taller than the surface's room ----------------------------
        Item {
            id: list
            visible: Weather.hasPlace
            Layout.fillWidth: true
            Layout.preferredHeight: Weather.hasPlace ? Math.min(body.implicitHeight, v.maxHeight - v.chrome) : 0
            clip: true
            Flickable {
                id: flick
                anchors.fill: parent
                contentHeight: body.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                ColumnLayout {
                    id: body
                    width: flick.width
                    spacing: Theme.spaceM

                    // loading: a skeleton of the sections
                    ColumnLayout {
                        visible: Weather.hasPlace && !v.f && Weather.loading
                        Layout.fillWidth: true
                        spacing: Theme.spaceS
                        Accessible.name: "Loading the forecast"
                        Repeater {
                            model: [Theme.rowHeight * 2, Theme.rowHeight * 2, Theme.rowHeight * 3]
                            Rectangle {
                                required property real modelData
                                Layout.fillWidth: true
                                implicitHeight: modelData
                                radius: Theme.radius
                                color: Theme.fill
                                SequentialAnimation on opacity {
                                    running: Theme.animate && visible   // a hidden panel's pulse would still tick every frame
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 0.5; duration: Theme.pulse; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1; duration: Theme.pulse; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }

                    // now: the chosen details
                    PanelPart {
                        visible: !!v.f && Weather.c.details.length > 0
                        shown: v.shown; order: 2
                        ColumnLayout {
                            width: parent.width
                            spacing: Theme.spaceS
                            Cap { text: "Now" }
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 3
                                columnSpacing: Theme.spaceS
                                rowSpacing: Theme.spaceS
                                Repeater {
                                    model: v.f ? Weather.c.details.map(v.tile).filter(t => t) : []
                                    Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        implicitHeight: tileText.implicitHeight + Theme.spaceS * 2
                                        radius: Theme.radius
                                        color: Theme.fill
                                        Column {
                                            id: tileText
                                            anchors { left: parent.left; right: parent.right; leftMargin: Theme.spaceM; rightMargin: Theme.spaceXs; verticalCenter: parent.verticalCenter }
                                            spacing: 1
                                            Row {
                                                spacing: Theme.spaceXs
                                                Text { text: modelData[0]; color: Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.fontCaption } }
                                                Text { text: modelData[1]; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.Medium } }
                                            }
                                            Text { width: parent.width; elide: Text.ElideRight; text: modelData[2]; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold; features: { "tnum": 1 } } }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // hours
                    PanelPart {
                        visible: !!v.f && v.f.hours.length > 0
                        shown: v.shown; order: 3
                        ColumnLayout {
                            width: parent.width
                            spacing: Theme.spaceS
                            Cap { text: "Next hours" }
                        Rectangle {
                            visible: !!f && f.hours.length > 0
                            Layout.fillWidth: true
                            implicitHeight: strip.contentHeight + Theme.spaceM
                            radius: Theme.radius
                            color: Theme.fill
                            Flickable {
                                id: strip
                                anchors { fill: parent; margins: Theme.spaceS }
                                contentWidth: hourRow.width
                                contentHeight: hourRow.height
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                flickableDirection: Flickable.HorizontalFlick
                                // a mouse wheel has no sideways: turning it scrolls the hours
                                WheelHandler {
                                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                    onWheel: ev => strip.contentX = Math.max(0, Math.min(strip.contentWidth - strip.width, strip.contentX - (ev.angleDelta.y || ev.angleDelta.x) / 2))
                                }
                                Item {
                                    id: hourRow
                                    readonly property var hs: f ? f.hours : []
                                    readonly property real lo: hs.length ? Math.min(...hs.map(h => h.temp)) : 0
                                    readonly property real hi: hs.length ? Math.max(...hs.map(h => h.temp)) : 0
                                    readonly property real graphTop: Theme.fontCaption + Theme.iconSmall + Theme.spaceM + Theme.fontLabel
                                    readonly property real graphH: Theme.fontLabel * 2
                                    function yOf(t) { return graphTop + (hi - t) / Math.max(1, hi - lo) * graphH }
                                    width: hs.length * v.hourW
                                    readonly property bool anyRain: hs.some(h => h.rain >= 5)
                                    height: graphTop + graphH + Theme.spaceXs + (anyRain ? Theme.spaceL + Theme.fontCaption + Theme.spaceXs : 0)

                                    Shape {
                                        anchors.fill: parent
                                        preferredRendererType: Shape.CurveRenderer
                                        ShapePath {
                                            strokeColor: Theme.accent
                                            strokeWidth: 2
                                            fillColor: "transparent"
                                            capStyle: ShapePath.RoundCap
                                            joinStyle: ShapePath.RoundJoin
                                            PathPolyline {
                                                path: hourRow.hs.map((h, i) => Qt.point((i + 0.5) * v.hourW, hourRow.yOf(h.temp)))
                                            }
                                        }
                                    }
                                    Repeater {
                                        model: hourRow.hs
                                        Item {
                                            id: hr
                                            required property var modelData
                                            required property int index
                                            x: index * v.hourW
                                            width: v.hourW
                                            height: hourRow.height
                                            Text { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top } text: hr.index === 0 ? "Now" : hr.modelData.time.slice(0, 2); color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } } }
                                            Text { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.fontCaption + Theme.spaceXs } text: Weather.glyphOf(hr.modelData.code, hr.modelData.day); color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.iconSmall } }
                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                y: hourRow.yOf(hr.modelData.temp) - height - Theme.spaceXs
                                                text: Math.round(hr.modelData.temp) + "°"
                                                color: Theme.text
                                                font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium; features: { "tnum": 1 } }
                                            }
                                            Rectangle { x: parent.width / 2 - 3; y: hourRow.yOf(hr.modelData.temp) - 3; width: 6; height: 6; radius: 3; color: Theme.accent }
                                            Rectangle {   // rain chance: a bar under the line, the figure when it matters
                                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.fontCaption + Theme.spaceXs }
                                                width: 4; height: Math.max(2, hr.modelData.rain / 100 * Theme.spaceL)
                                                radius: 2
                                                color: v.rain
                                                visible: hr.modelData.rain >= 5
                                            }
                                            Text {
                                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                                                text: hr.modelData.rain >= 20 ? hr.modelData.rain + "%" : ""
                                                color: v.rain
                                                font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold; features: { "tnum": 1 } }
                                            }
                                        }
                                    }
                                }
                            }
                            Rectangle {   // more hours to the right: the strip fades out instead of cutting a column in half
                                visible: strip.contentX < strip.contentWidth - strip.width - 1
                                anchors { right: strip.right; top: strip.top; bottom: strip.bottom }
                                width: Theme.spaceXl
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: Qt.alpha(Theme.fill, 0) }
                                    GradientStop { position: 1; color: Theme.fill }
                                }
                            }
                        }
                        }
                    }

                    // days
                    PanelPart {
                        visible: dayBox.ds.length > 0
                        shown: v.shown; order: 4
                        ColumnLayout {
                            width: parent.width
                            spacing: Theme.spaceS
                            Cap { text: "Next days" }
                        Rectangle {
                            id: dayBox
                            readonly property var ds: f ? f.days.slice(0, Weather.c.days) : []
                            visible: ds.length > 0
                            Layout.fillWidth: true
                            implicitHeight: dayList.implicitHeight + Theme.spaceS * 2
                            radius: Theme.radius
                            color: Theme.fill
                            readonly property real lo: ds.length ? Math.min(...ds.map(d => d.min)) : 0
                            readonly property real hi: ds.length ? Math.max(...ds.map(d => d.max)) : 0
                            Column {
                                id: dayList
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceS; leftMargin: Theme.spaceM; rightMargin: Theme.spaceM }
                                Repeater {
                                    model: dayBox.ds
                                    Item {
                                        id: dayRow
                                        required property var modelData
                                        required property int index
                                        width: dayList.width
                                        height: Theme.fontLabel + Theme.spaceM * 2
                                        Text {
                                            id: dayName
                                            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                            width: 46
                                            text: dayRow.index === 0 ? "Today" : Qt.locale("en_GB").toString(dayRow.modelData.date, "ddd")
                                            color: Theme.text
                                            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium }
                                        }
                                        Text {
                                            id: dayIcon
                                            anchors { left: dayName.right; verticalCenter: parent.verticalCenter }
                                            width: 24
                                            text: Weather.glyphOf(dayRow.modelData.code, true)
                                            color: Theme.text
                                            font { family: Theme.iconFont; pixelSize: Theme.iconSmall }
                                        }
                                        Text {
                                            id: dayRain
                                            anchors { left: dayIcon.right; verticalCenter: parent.verticalCenter }
                                            width: 34
                                            text: dayRow.modelData.rain >= 20 ? dayRow.modelData.rain + "%" : ""
                                            color: v.rain
                                            font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold; features: { "tnum": 1 } }
                                        }
                                        Text {
                                            id: dayMin
                                            anchors { left: dayRain.right; verticalCenter: parent.verticalCenter }
                                            width: 32
                                            horizontalAlignment: Text.AlignRight
                                            text: Math.round(dayRow.modelData.min) + "°"
                                            color: Theme.subtext
                                            font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } }
                                        }
                                        Rectangle {
                                            id: track
                                            anchors { left: dayMin.right; leftMargin: Theme.spaceS; right: dayMax.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                                            height: 4; radius: 2
                                            color: Theme.fillActive
                                            readonly property real span: Math.max(1, dayBox.hi - dayBox.lo)
                                            Rectangle {
                                                x: (dayRow.modelData.min - dayBox.lo) / track.span * track.width
                                                width: Math.max(height, (dayRow.modelData.max - dayRow.modelData.min) / track.span * track.width)
                                                height: parent.height; radius: 2
                                                gradient: Gradient {
                                                    orientation: Gradient.Horizontal
                                                    GradientStop { position: 0; color: Theme.accent2 }
                                                    GradientStop { position: 1; color: Theme.accent }
                                                }
                                            }
                                        }
                                        Text {
                                            id: dayMax
                                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                            width: 32
                                            horizontalAlignment: Text.AlignRight
                                            text: Math.round(dayRow.modelData.max) + "°"
                                            color: Theme.text
                                            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium; features: { "tnum": 1 } }
                                        }
                                    }
                                }
                            }
                        }
                        }
                    }
                }
            }
            Rectangle {   // the list goes on below: a fade at its foot
                visible: flick.contentY + flick.height < flick.contentHeight - 1
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: Theme.spaceXl
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(Theme.glassStrong, 0) }
                    GradientStop { position: 1; color: Theme.glassStrong }
                }
            }
        }

        // ---- how fresh the data is, who it comes from, and the settings ------------------------------------
        PanelPart {
            id: foot
            shown: v.shown; order: 5
            RowLayout {
                width: parent.width
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.spaceXs
                    spacing: 0
                    Text {
                        visible: !!v.f
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: Weather.stale ? "Couldn't update · last " + Qt.formatTime(Weather.updated, "HH:mm")
                            : Weather.loading ? "Updating…" : "Updated " + Qt.formatTime(Weather.updated, "HH:mm")
                        color: Weather.stale ? Theme.warning : Theme.muted
                        font { family: Theme.font; pixelSize: Theme.fontCaption }
                    }
                    Text { text: "Weather: Open-Meteo"; color: Theme.muted; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                }
                PanelFoot { Layout.fillWidth: false; page: "weather"; label: "Weather settings"; onActivated: v.close() }
            }
        }
    }

    // a section's small header
    component Cap: Text {
        Layout.leftMargin: Theme.spaceXs
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold; capitalization: Font.AllUppercase; letterSpacing: 0.6 }
    }
}
