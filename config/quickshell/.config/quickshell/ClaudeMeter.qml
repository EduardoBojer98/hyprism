import QtQuick

// A thin bar in the Claude panel: how full something is (a session's context, your plan). Amber from 70 %, red from 85 %;
// the figure always stands beside it in words.
Rectangle {
    id: meter
    property real part: 0                // 0..1
    property bool plain: false           // not a limit: always in `tone`
    property color tone: Theme.accent
    implicitHeight: 4
    radius: Theme.radius === 0 ? 0 : 2
    color: Theme.fillActive
    Rectangle {
        width: Math.max(parent.height, parent.width * Math.min(1, meter.part)); height: parent.height
        radius: parent.radius
        color: meter.plain ? meter.tone : meter.part >= 0.85 ? Theme.error : meter.part >= 0.7 ? Theme.warning : Theme.subtext
        Behavior on width { enabled: Theme.animate; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    }
}
