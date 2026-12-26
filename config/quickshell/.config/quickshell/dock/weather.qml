import QtQuick
import qs

// Weather: the sky outside, in its own colours, and the temperature on it. Click opens the forecast.
DockBody {
    id: b
    readonly property var tones: Weather.skyTones(Weather.code, !Weather.isDay, false)
    shown: Weather.ready
    tip: Weather.ready ? (Weather.city ? Weather.city + ": " : "") + Math.round(Weather.temperature) + "°  " + Weather.condition
                         + "  ·  feels like " + Math.round(Weather.feelsLike) + "°" : "Weather"
    function primary() { w.beside(); Weather.toggle(dock.screen?.name ?? "") }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: b.tones[0] }
            GradientStop { position: 1; color: b.tones[1] }
        }
    }
    BarIcon {
        id: sky
        property real bob: 0
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round(b.s * 0.07) + bob }
        size: Math.round(b.s * 0.46)
        kind: Weather.drawn
        tone: Theme.onImage
        mark: "#ffd569"   // palette: the sun, as WeatherSky draws it
        SequentialAnimation on bob {   // hover: it drifts
            running: b.w.lit
            loops: Animation.Infinite
            onRunningChanged: if (!running) sky.bob = 0
            NumberAnimation { to: -b.s * 0.05; duration: Theme.pulse; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0; duration: Theme.pulse; easing.type: Easing.InOutSine }
        }
    }
    DockBody.Figure {
        anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: Math.round(b.s * 0.04); bottom: parent.bottom; bottomMargin: Math.round(b.s * 0.03) }   // the degree sign hangs right
        text: Math.round(b.w.opt("show") === "feels" ? Weather.feelsLike : Weather.temperature) + "°"
        color: Theme.onImage
        font.pixelSize: Math.round(b.s * 0.36)
    }
}
