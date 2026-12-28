import Quickshell
import QtQuick

// Clawd, the little creature of Claude Code, drawn from squares on the grid the terminal draws it on: a body, two arms,
// four legs, two eyes. It moves frame by frame like a sprite, and only while it can be seen.
//   mood   alert (hops and waves), work (scuttles and types), happy (cheers), sleep (breathes)
//   props  what it has around it when it is large: a laptop, a "!", confetti, z's
// Reduced motion: it holds the mood's pose.
Item {
    id: clawd
    property string mood: "sleep"
    property real size: 1.5                  // one square, px; rounded to whole screen pixels so the edges stay sharp
    property bool props: false
    property bool frantic: false             // waited too long: red in the face, jumping without a rest
    readonly property real dpr: QsWindow.window?.devicePixelRatio ?? 1
    readonly property real u: Math.max(1, Math.round(size * dpr)) / dpr
    property color clay: angry ? "#d9443a" : "#d97757"  // palette: Claude's own colour, the same in every theme; red when frantic
    readonly property bool angry: frantic && mood === "alert"
    Behavior on clay { ColorAnimation { duration: Theme.anim } }
    readonly property color ink: "#1f1e1d"   // palette
    implicitWidth: 16 * u
    implicitHeight: 10 * u
    Accessible.ignored: true                 // what it says is said in words beside it

    property int f: 0
    // work comes in bursts and a cheer now and then: without the rest each one on screen redraws its whole window 7 to 9 times a
    // second, for hours. Large, in the open panel (props), it goes on without a rest
    readonly property bool resting: !props && (mood === "work" ? f % 12 === 0 && f > 0 : mood === "happy" && f % 30 === 18)
    onMoodChanged: f = 0
    Timer {
        running: clawd.visible && Theme.moves
        interval: clawd.resting ? Theme.pulse * (clawd.mood === "happy" ? 12 : 5) : clawd.angry ? 60 : ({ alert: 90, work: 140, happy: 110, sleep: 1500 })[clawd.mood]
        repeat: true
        onTriggered: clawd.f = (clawd.f + 1) % 240   // every cycle below divides it
    }
    // lift: off the ground; squat: the body lower; legs: each one's lift; left, right: the arms' lift; look: the eyes'
    readonly property var pose: {
        const hops = [0, 2, 3, 3, 2, 0], step = f % 2
        if (mood === "alert") {
            const t = angry ? f % 12 : f % 20, up = t < 12 ? hops[t % 6] : 0
            return { lift: up, squat: t < 12 && t % 6 === 0 ? 1 : 0, legs: [0, 0, 0, 0], left: t < 12 ? 2 : 1, right: t < 12 ? 2 : step ? 4 : 2, eyes: "wide", look: 0 }
        }
        if (mood === "work")
            return { lift: 0, squat: 0, legs: [step, 1 - step, step, 1 - step], left: step, right: 1 - step, eyes: f % 24 === 23 ? "shut" : "open", look: [0, 1, 0, -1][Math.floor(f / 10) % 4] }
        if (mood === "happy") {
            const t = f % 30
            return { lift: t < 6 ? hops[t] : 0, squat: t === 0 ? 1 : 0, legs: [0, 0, 0, 0], left: 1 + (t < 18 ? step : 0), right: 2 - (t < 18 ? step : 0), eyes: "smile", look: 0 }
        }
        return { lift: 0, squat: 1 + step, legs: [0, 0, 0, 0], left: -1, right: -1, eyes: "shut", look: 0 }
    }

    // a rectangle in squares
    component Px: Rectangle {
        property real gx
        property real gy
        property real gw: 1
        property real gh: 1
        x: gx * clawd.u; y: gy * clawd.u
        width: gw * clawd.u; height: gh * clawd.u
        color: clawd.clay
        antialiasing: false
    }

    function poke() { spin.restart() }
    ParallelAnimation {   // poked: a somersault
        id: spin
        NumberAnimation { target: body; property: "rotation"; from: 0; to: 360; duration: Theme.pop * 2; easing.type: Easing.OutBack }
        SequentialAnimation {
            NumberAnimation { target: body; property: "jump"; to: 4; duration: Theme.pop; easing.type: Easing.OutQuad }
            NumberAnimation { target: body; property: "jump"; to: 0; duration: Theme.pop; easing.type: Easing.OutBounce }
        }
    }

    Item {
        id: body
        property real jump: 0
        width: clawd.width; height: clawd.height
        y: -(clawd.pose.lift + jump) * clawd.u
        x: clawd.angry && Theme.moves ? (clawd.f % 2 - 0.5) * clawd.u : 0   // shaking
        Repeater {
            model: [3, 5, 10, 12]
            Px { required property int modelData; required property int index; gx: modelData; gy: 8; gh: 2 - clawd.pose.legs[index] }
        }
        Px { gx: 0; gy: 4 + clawd.pose.squat - clawd.pose.left; gw: 2.5; gh: 2 }      // half a square under the body: no seam
        Px { gx: 13.5; gy: 4 + clawd.pose.squat - clawd.pose.right; gw: 2.5; gh: 2 }
        Px { id: trunk; gx: 2; gy: clawd.pose.squat; gw: 12; gh: 8.5 - clawd.pose.squat }
        Repeater {
            model: [4, 11]
            Item {
                id: eye
                required property int modelData
                readonly property string kind: clawd.pose.eyes
                x: (modelData + clawd.pose.look) * clawd.u; y: clawd.pose.squat * clawd.u
                Px { visible: eye.kind === "open"; gx: 0; gy: 2; gh: 2; color: clawd.ink }
                Px { visible: eye.kind === "wide"; gx: 0; gy: 1; gh: 3; color: clawd.ink }
                Px { visible: eye.kind === "shut"; gx: -0.5; gy: 3; gw: 2; color: clawd.ink }
                Px { visible: eye.kind === "smile"; gx: 0; gy: 2; color: clawd.ink }
                Px { visible: eye.kind === "smile"; gx: -1; gy: 3; color: clawd.ink }
                Px { visible: eye.kind === "smile"; gx: 1; gy: 3; color: clawd.ink }
            }
        }
    }

    Loader {
        active: clawd.props
        sourceComponent: Item {
            Item {   // the laptop, seen from behind
                visible: clawd.mood === "work"
                Px { gx: 3.5; gy: 5; gw: 9; gh: 5; color: "#b8b5ad" }        // palette
                Px { gx: 2.5; gy: 10; gw: 11; gh: 0.5; color: "#8d8a83" }    // palette
                Px { gx: 7.5; gy: 7; color: "#f0eee6" }                      // palette
            }
            Item {   // "!", beside the raised arm
                visible: clawd.mood === "alert"
                y: clawd.f % 4 < 2 ? 0 : -clawd.u / 2
                Px { gx: 18; gy: -3; gw: 1.5; gh: 4; color: Theme.warning }
                Px { gx: 18; gy: 2; gw: 1.5; gh: 1.5; color: Theme.warning }
            }
            Repeater {   // confetti, falling
                model: clawd.mood === "happy" ? [[-2, 0], [1, 7], [5, 3], [9, 11], [13, 5], [17, 9]] : []
                Px {
                    required property var modelData
                    required property int index
                    readonly property int t: (clawd.f + modelData[1]) % 15
                    gx: modelData[0]; gy: t - 6
                    opacity: t < 11 ? 1 : (15 - t) / 5
                    color: [Theme.accent, Theme.warning, Theme.success][index % 3]
                }
            }
            Repeater {
                model: clawd.mood === "sleep" ? 3 : 0
                Text {
                    required property int index
                    x: (14.5 + index * 1.8) * clawd.u; y: -(1 + index * 2.2) * clawd.u - height / 2
                    text: "z"
                    color: Theme.subtext
                    opacity: !Theme.moves || clawd.f % 4 >= index ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.anim } }
                    font { family: Theme.monoFont; pixelSize: clawd.u * (2.6 + index * 0.7); weight: Font.Bold }
                }
            }
        }
    }
}
