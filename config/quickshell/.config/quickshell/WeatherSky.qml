import QtQuick
import QtQuick.Shapes
import "WeatherSums.js" as Sums

// The sky over a place, drawn: its colour from the weather and the hour, the sun (or the moon, in its real phase) at
// its real place between rising and setting, clouds, and rain or snow that falls while the panel is open. The hills at
// the foot are the panel's own ground, so the panel reads as the land under it.
Item {
    id: sky
    property int code: -1
    property bool night: false
    property real at: 0.5               // the light's way from rising (0, left) to setting (1, right)
    property bool south: false          // the moon is seen the other way up south of the equator
    property bool run: false            // rain and snow fall (off while the panel is closed)
    property real phase: 0.5            // the moon: 0 new, 0.5 full
    clip: true

    readonly property string kind: Weather.iconOf(Math.max(0, code), !night)   // nothing known yet: a clear sky
    readonly property bool falling: ["rain", "snow", "storm"].includes(kind)
    readonly property bool covered: falling || kind === "fog" || kind === "cloudy"
    readonly property bool low: !covered && !night && Math.min(at, 1 - at) < 0.12   // the sun near the horizon
    readonly property real ground: height - 16         // where the light rises and sets
    // the light's way: an arc in the right half, clear of the temperature
    readonly property real riseX: width * 0.52
    readonly property real setX: width - 30
    readonly property real arcH: ground - 34
    function arcX(t) { return riseX + (setX - riseX) * (1 - Math.cos(Math.PI * t)) / 2 }
    function arcY(t) { return ground - Math.sin(Math.PI * t) * arcH }

    // top and foot of the sky; dark enough everywhere for light text (palette)
    readonly property var tones: night ? (kind === "snow" ? ["#141b2b", "#36435a"] : falling || covered ? ["#0b1119", "#263443"] : ["#070b1f", "#23305f"])   // palette
        : low ? ["#2b3a6b", "#a85a3c"]   // palette
        : kind === "storm" ? ["#1c1d2e", "#434060"] : kind === "rain" ? ["#2b3a48", "#4d6375"]   // palette
        : kind === "snow" ? ["#4a5a6d", "#66788f"] : covered ? ["#414d59", "#62707d"] : ["#174a87", "#35719f"]   // palette

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: sky.tones[0] }
            GradientStop { position: 1; color: sky.tones[1] }
        }
    }

    // stars: always the same ones, fewer behind clouds
    Repeater {
        model: !sky.night || sky.covered ? 0 : sky.kind === "partNight" ? 14 : 34
        Rectangle {
            required property int index
            x: (index * 97 + 13) % sky.width
            y: (index * 41 + 7) % (sky.ground - 20)
            width: index % 5 === 0 ? 2 : 1; height: width; radius: 1
            color: Theme.onImage
            opacity: 0.35 + (index % 4) * 0.15
        }
    }

    // the way of the light: the part behind it is brighter than the part ahead
    Repeater {
        model: 25
        Rectangle {
            required property int index
            readonly property real t: index / 24
            x: sky.arcX(t) - 1; y: sky.arcY(t) - 1
            width: 2; height: 2; radius: 1
            color: Theme.onImage
            opacity: t <= sky.at ? 0.6 : 0.25
        }
    }
    Shape {
        x: sky.arcX(sky.at); y: sky.arcY(sky.at)
        opacity: sky.covered ? 0.55 : 1
        preferredRendererType: Shape.CurveRenderer
        ShapePath {   // its glow
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerRadius: 44; focalRadius: 0
                GradientStop { position: 0; color: sky.night ? "#66cfd8f0" : "#99ffd98a" }   // palette
                GradientStop { position: 1; color: "#00ffffff" }   // palette
            }
            PathAngleArc { radiusX: 44; radiusY: 44; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {   // the sun, or the dark side of the moon
            strokeColor: "transparent"
            fillColor: sky.night ? "#39435f" : "#ffd569"   // palette
            PathAngleArc { radiusX: 12; radiusY: 12; startAngle: 0; sweepAngle: 360 }
        }
    }
    Shape {
        visible: sky.night
        x: sky.arcX(sky.at); y: sky.arcY(sky.at)
        rotation: sky.south ? 180 : 0
        transformOrigin: Item.TopLeft
        opacity: sky.covered ? 0.55 : 1
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillColor: "#eef1f8"   // palette
            PathSvg { path: Sums.moonPath(sky.phase, 12) }
        }
    }

    // clouds: [x, y, scale] as parts of the sky's width and height
    Repeater {
        model: sky.kind.startsWith("part") ? [[0.58, 0.30, 4.6], [0.80, 0.52, 3.2]]
             : sky.covered ? [[0.42, -0.22, 7.5], [0.66, 0.02, 6.4], [0.80, -0.30, 8], [0.06, -0.42, 8.5]] : []
        Shape {
            id: puff
            required property var modelData
            x: modelData[0] * sky.width; y: modelData[1] * sky.height
            width: 18; height: 18
            scale: modelData[2]
            transformOrigin: Item.TopLeft
            opacity: sky.night ? 0.22 : 0.34
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {   // lit from above, dissolving below
                    y1: 2; y2: 13
                    GradientStop { position: 0; color: "#e8eef6" }   // palette
                    GradientStop { position: 1; color: "#00e8eef6" }   // palette
                }
                PathSvg { path: "M5 13H13.2A2.9 2.9 0 0 0 13.6 7.2A4.6 4.6 0 0 0 4.9 6.6A3.2 3.2 0 0 0 5 13Z" }
            }
        }
    }
    Shape {   // lightning
        visible: sky.kind === "storm"
        x: sky.width * 0.74; y: sky.height * 0.42
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; fillColor: "#ffe08a"; PathSvg { path: "M14 0L0 26H11L5 48L26 18H14L22 0Z" } }   // palette
    }
    Repeater {   // fog lies in bands over the land
        model: sky.kind === "fog" ? 4 : 0
        Rectangle {
            required property int index
            x: sky.width * 0.46 + index * 37 % 50; y: sky.height * 0.3 + index * 18   // clear of the text
            width: sky.width * 0.42; height: 9; radius: 5
            color: "#e8eef6"; opacity: 0.13   // palette
        }
    }

    // rain or snow: one drawn sheet, repeated above itself, slides down; nothing is redrawn while it falls
    Item {
        id: fall
        visible: sky.falling
        width: sky.width; height: sky.height
        readonly property bool snow: sky.kind === "snow"
        readonly property int count: [51, 53, 55, 61, 71, 77, 80, 85].includes(sky.code) ? 26 : 52   // light, or steady and heavy
        readonly property string sheet: {
            let d = ""
            for (let i = 0; i < count; i++) {
                const x = i * 61.8 % sky.width, y = i * 37.3 % sky.height
                d += snow ? "M" + x + " " + y + "h0.1" : "M" + x + " " + y + "l-2.5 " + (7 + i % 4 * 2)
            }
            return d
        }
        Repeater {
            model: sky.falling ? 2 : 0
            Shape {
                required property int index
                y: -index * sky.height
                width: sky.width; height: sky.height
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Qt.alpha(Theme.onImage, fall.snow ? 0.7 : 0.32)
                    strokeWidth: fall.snow ? 2.6 : 1.2
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                    PathSvg { path: fall.sheet }
                }
            }
        }
        NumberAnimation on y {
            running: sky.run && sky.falling && Theme.moves
            from: 0; to: sky.height
            duration: Theme.pulse * (fall.snow ? 10 : 1.6)
            loops: Animation.Infinite
        }
    }

    // the land: far hills in the haze, the near one in the panel's ground
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillColor: Qt.alpha(Theme.islandGround, 0.45)
            PathSvg { path: "M0 " + (sky.height - 18) + "C" + sky.width * 0.2 + " " + (sky.height - 40) + " " + sky.width * 0.34 + " " + (sky.height - 12) + " " + sky.width * 0.55 + " " + (sky.height - 16)
                + "S" + sky.width * 0.85 + " " + (sky.height - 34) + " " + sky.width + " " + (sky.height - 14) + "V" + sky.height + "H0Z" }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: Qt.alpha(Theme.islandGround, 1)
            PathSvg { path: "M0 " + (sky.height - 6) + "C" + sky.width * 0.25 + " " + (sky.height - 2) + " " + sky.width * 0.4 + " " + (sky.height - 18) + " " + sky.width * 0.66 + " " + (sky.height - 13)
                + "S" + sky.width * 0.9 + " " + (sky.height - 4) + " " + sky.width + " " + (sky.height - 10) + "V" + (sky.height + 1) + "H0Z" }
        }
    }
}
