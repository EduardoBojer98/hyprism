import Quickshell
import QtQuick

// Network, Bluetooth, sound and battery in one item; a click opens the whole Control Center. Scroll: volume.
//   mode "icons"  drawn glyphs; the battery as a small drawn cell (most themes)
//   mode "words"  lowercase words and numbers: "wifi 82  vol 45  bat 72%" (Monolith)
//   mode "caps"   upper-case readout: "NET 82  VOL 45  BAT 72"
//   mode "mixed"  glyphs, each with its number: "<wifi> 82  <vol> 45  <bat> 72%" (Monolith, Console)
BarItem {
    id: st
    property string mode: "icons"
    property bool battery: Sys.hasBattery
    property color tone: Theme.text
    property int glyphSize: Theme.glyph + 1
    property string family: Theme.font
    active: ControlCenter.open
    opens: "controlcenter"
    onPressed: ControlCenter.toggle(st)
    onScrolled: d => Sys.nudgeVolume(d)
    // mixed: a number sits close to its glyph; the next glyph keeps its distance (leftPadding)
    spacing: mode === "icons" ? (vertical ? 10 : 12) : mode === "mixed" ? (vertical ? 10 : 4) : (vertical ? 4 : 16)

    readonly property bool words: mode === "words" || mode === "caps"
    readonly property bool mixed: mode === "mixed"
    readonly property bool caps: mode === "caps"
    readonly property int pairGap: mixed && !vertical ? 8 : 0   // extra room before the next glyph + number pair
    function say(s) { return caps ? s.toUpperCase() : s }
    // theme bar.dimLabels: a glyph with its number beside it is that number's label, dimmed
    readonly property color labelTone: Theme.barStyle.dimLabels === true && mixed && !vertical ? Theme.barDim : tone
    readonly property string netText: Sys.wired ? say("eth") : !Sys.wifiOn ? say("wifi off") : Sys.signal < 0 ? say("offline") : say("wifi ") + Sys.signal
    readonly property string volText: Sys.muted ? say("muted") : say("vol ") + Math.round(Sys.volume * 100)
    readonly property string batText: say("bat ") + Sys.batteryPct + "%" + (Sys.charging ? "+" : Sys.holding ? "=" : "")
    readonly property var wordList: [["network", netText], ["bluetooth", Sys.btOn ? (Sys.btLinked ? say("bt on") : say("bt")) : ""], ["volume", volText],
                                     ["battery", battery && Config.bar.batteryPercent !== "off" ? batText : ""]].filter(w => w[1])

    // ---- modes that are on: recording (click the dot to stop), Do Not Disturb, Caffeine ----
    Rectangle {
        visible: Sys.recording
        width: 10; height: 10; radius: 5
        color: Theme.error
        SequentialAnimation on opacity { running: Sys.recording && Theme.animate; loops: Animation.Infinite; NumberAnimation { to: 0.35; duration: Theme.pulse } NumberAnimation { to: 1; duration: Theme.pulse } }
        MouseArea { anchors.fill: parent; anchors.margins: -6; Accessible.role: Accessible.Button; Accessible.name: "Stop recording"; Accessible.onPressAction: Quickshell.execDetached(["record", "stop"]); cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["record", "stop"]) }
    }
    // mixed: a mode's glyph keeps the same distance to the next glyph as a glyph + number pair does (rightPadding)
    Pair { visible: Notifications.dnd; rightPadding: st.pairGap; BarIcon { kind: "bellOff"; size: st.glyphSize; tone: st.tone } }
    Pair { visible: Caffeine.active; rightPadding: st.pairGap; BarIcon { kind: "cup"; size: st.glyphSize; tone: st.tone } }

    // ---- words ----
    Repeater {
        model: st.words ? st.wordList.map(w => w[1]) : []
        Text {
            required property string modelData
            text: modelData
            color: modelData.indexOf("%") > 0 && Sys.batteryLow ? Theme.error : st.tone
            font { family: st.family; pixelSize: Theme.fontLabel; letterSpacing: st.caps ? 1 : 0; features: { "tnum": 1 } }
        }
    }

    // ---- icons ----
    Pair { visible: !st.words; BarIcon { kind: Sys.wired ? "wired" : "wifi"; level: Sys.signal / 100; on: Sys.wired || Sys.wifiOn; size: st.glyphSize; tone: Sys.wired ? st.tone : st.labelTone } }
    Num { visible: st.mixed && !st.vertical && !Sys.wired && Sys.signal >= 0; text: Sys.signal }
    Pair { visible: !st.words && Sys.btOn; leftPadding: st.pairGap; BarIcon { kind: "bluetooth"; lit: Sys.btLinked; size: st.glyphSize; tone: Sys.btLinked ? st.tone : Theme.barDim } }
    Pair { visible: !st.words; leftPadding: st.pairGap; BarIcon { kind: "volume"; level: Sys.volume; on: !Sys.muted; size: st.glyphSize; tone: Sys.muted ? Theme.barDim : st.labelTone } }
    Num { visible: st.mixed && !st.vertical && !Sys.muted; text: Math.round(Sys.volume * 100) }
    BarBattery {   // a gap before it in mixed mode, like the other glyph + value pairs
        visible: !st.words && st.battery
        leftPadding: st.pairGap
        tone: st.tone; family: st.family; vertical: st.vertical
    }

    component Pair: Row {}   // an icon with room beside it (mixed mode)
    component Num: Text {   // a number beside its glyph (mixed mode)
        color: st.tone
        font { family: st.family; pixelSize: Theme.fontLabel; features: { "tnum": 1 } }
    }
}
