import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

// A live picture of the lock screen for Settings > Lock Screen: the same layout hyprlock gets
// (LockScreen.layout: position from an edge or the middle, y up, text in points, on a 1600x1000 screen) over the
// chosen background with its blur and brightness, scaled to this item. Set radius for rounded corners.
ClippingRectangle {
    id: lp

    property string source: ""          // background image path
    property int blur: 3                // hyprlock blur passes (0..6)
    property real brightness: 0.72
    property string style: LockScreen.style   // any design, for the pictures of each choice
    property string field: "idle"       // the password field's state to show: idle | typing | wrong | caps

    readonly property real s: width / 1600
    property date now: new Date()
    Timer { running: lp.visible; interval: 1000; repeat: true; onTriggered: lp.now = new Date() }

    color: Theme.base

    Image {
        id: bg
        anchors.fill: parent
        source: lp.source ? "file://" + lp.source : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1280   // one size, so the previews share one decoded picture
        asynchronous: true
        visible: lp.blur === 0
    }
    MultiEffect {
        anchors.fill: parent
        source: bg
        visible: bg.status === Image.Ready && lp.blur > 0
        blurEnabled: true
        blur: Math.min(1, lp.blur / 6)
        blurMax: 48
        autoPaddingEnabled: false
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: 1 - lp.brightness }   // as hyprlock's dimming shape

    Repeater {
        model: LockScreen.layout(lp.style)
        Item {
            id: el
            required property var modelData
            readonly property var e: modelData
            readonly property bool isText: !["input", "avatar", "shape"].includes(e.role)
            width: isText ? label.implicitWidth : e.w * lp.s
            height: isText ? label.implicitHeight : e.full ? lp.height : e.hgt * lp.s
            x: e.h === "left" ? e.x * lp.s : e.h === "right" ? lp.width - width + e.x * lp.s : (lp.width - width) / 2 + e.x * lp.s
            y: e.v === "top" ? -e.y * lp.s : e.v === "bottom" ? lp.height - height - e.y * lp.s : (lp.height - height) / 2 - e.y * lp.s

            Text {
                id: label
                visible: el.isText && (el.e.role !== "caps" || lp.field === "caps")
                text: el.isText ? LockScreen.previewText(el.e, lp.now) : ""
                textFormat: Text.PlainText
                color: LockScreen.tone(el.e.colour)
                font {
                    family: el.e.display ? Theme.displayFont : Theme.font
                    pixelSize: Math.max(2, Math.round((el.e.size ?? 10) * 1.33 * lp.s))
                    weight: el.e.weight ?? Font.Normal
                }
                // as hyprlock's label shadow
                layer.enabled: el.isText && LockScreen.shadowed(el.e)
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, 0.8); shadowBlur: 0.4; shadowVerticalOffset: 0; shadowHorizontalOffset: 0 }
            }
            Rectangle {
                visible: el.e.role === "shape"
                anchors.fill: parent
                radius: (el.e.r ?? 0) * lp.s
                color: LockScreen.tone(el.e.colour)
            }
            Rectangle {   // the password field; hyprlock colours its outline by state
                visible: el.e.role === "input"
                anchors.fill: parent
                radius: (el.e.r ?? 0) * lp.s
                color: LockScreen.tone(el.e.colour)
                border { width: Math.max(1, 2 * lp.s); color: lp.field === "wrong" ? Theme.error : lp.field === "caps" ? Theme.warning : Theme.strokeStrong }
                readonly property bool typed: lp.field === "typing" || lp.field === "caps"
                Row {
                    visible: parent.typed
                    anchors.centerIn: parent
                    spacing: 5 * lp.s
                    Repeater { model: 6; Rectangle { width: 12 * lp.s; height: width; radius: width / 2; color: Theme.text } }
                }
                Text {   // the placeholder, or the failure hyprlock writes in
                    visible: !parent.typed
                    anchors.centerIn: parent
                    text: lp.field === "wrong" ? "Authentication failed" : LockScreen.placeholder(lp.style, LockScreen.kbdName)
                    color: lp.field === "wrong" ? Theme.error : Theme.subtext
                    font { family: Theme.font; pixelSize: Math.max(2, Math.round((el.e.hgt ?? 50) * 0.25 * 1.33 * lp.s)) }
                }
            }
            ClippingRectangle {   // your picture, with an accent ring
                visible: el.e.role === "avatar"
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border { width: Math.max(1, 2 * lp.s); color: LockScreen.accent }
                Image {
                    anchors.fill: parent
                    source: el.e.role === "avatar" ? "file://" + LockScreen.avatarPath : ""
                    sourceSize.width: 256
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
        }
    }
}
