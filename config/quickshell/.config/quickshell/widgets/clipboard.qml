import QtQuick
import Quickshell
import qs

// Clipboard: what you copied last. A click puts it back on the clipboard.
WidgetBody {
    id: b
    readonly property int fits: tall ? 8 : 3
    property string copied: ""
    onLiveChanged: { copied = ""; if (live) { Clipboard.now = new Date(); Clipboard.reload() } }
    Component.onCompleted: if (live) Clipboard.reload()
    readonly property var glyphs: ({ link: "\u{F0337}", image: "\u{F02E9}", files: "\u{F0214}", colour: "\u{F03D8}", text: "\u{F09A8}" })
    WidgetLabel { visible: Clipboard.entries.length === 0; anchors.centerIn: parent; look: "caption"; text: "What you copy shows up here" }
    WidgetHead { id: head; anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad } glyph: "\u{F014C}"; title: "Clipboard"; tone: b.tone }
    Column {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: Theme.spaceS }
        Repeater {
            model: ScriptModel { values: Clipboard.entries.slice(0, b.fits).map(e => e.id) }
            WidgetRow {
                id: row
                required property string modelData
                readonly property var e: Clipboard.entries.find(x => x.id === modelData) ?? ({ type: "text", preview: "" })
                readonly property string words: e.type === "image" ? "Picture, " + Clipboard.sizeText(e.size ?? 0) : String(e.preview ?? "").trim().replace(/\s+/g, " ").slice(0, 200)
                width: list.width; height: list.height / b.fits
                label: "Copy " + words
                onClicked: { Clipboard.run(["copy", modelData]); b.copied = modelData }
                Text {
                    id: mark
                    x: Theme.spaceS - 2; width: Theme.glyphL; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
                    text: b.copied === row.modelData ? "\u{F012C}" : b.glyphs[row.e.type] ?? b.glyphs.text
                    color: b.copied === row.modelData ? b.tone : Theme.subtext
                    font { family: Theme.iconFont; pixelSize: Theme.glyph }
                }
                WidgetLabel { anchors { left: mark.right; leftMargin: Theme.spaceS; right: said.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter } text: row.words }
                WidgetLabel { id: said; anchors { right: parent.right; rightMargin: Theme.spaceS - 2; verticalCenter: parent.verticalCenter } look: "caption"; text: b.copied === row.modelData ? "Copied" : "" }
            }
        }
    }
}
