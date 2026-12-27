import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Recent files: the newest in your Downloads folder, or the one chosen in Settings > Widgets. A click opens one.
WidgetBody {
    id: b
    readonly property int fits: tall ? 7 : 3
    property var list: []                  // { path, name, size, time }
    property bool read: false
    onLiveChanged: if (live) reader.running = true
    Component.onCompleted: if (live) reader.running = true
    // names with a line break in them are left out: they would read as two files
    Process {
        id: reader
        command: ["sh", "-c", 'd=$1; case $d in "~"*) d=$HOME${d#"~"} ;; esac; [ -n "$d" ] || d=$(xdg-user-dir DOWNLOAD 2>/dev/null) || d=$HOME/Downloads; find "$d" -maxdepth 1 -type f ! -name ".*" ! -name "*\n*" ! -name "*.part" ! -name "*.crdownload" -printf "%T@\\t%s\\t%p\\n" 2>/dev/null | sort -rn | head -7', "files", Config.widgets.folder]
        stdout: StdioCollector {
            onStreamFinished: {
                b.list = text.split("\n").filter(l => l).map(l => { const p = l.split("\t"), path = p.slice(2).join("\t"); return { path: path, name: path.split("/").pop(), size: Number(p[1]), time: Number(p[0]) * 1000 } })
                b.read = true
            }
        }
    }
    function type(name) { const m = /\.([A-Za-z0-9]{1,4})$/.exec(name); return m ? m[1].toUpperCase() : "" }
    // a colour for each kind, so a list is read at a glance
    function hueOf(t) {
        return Theme.hue(/^(PNG|JPG|JPEG|WEBP|GIF|SVG)$/.test(t) ? 290 : t === "PDF" ? 5 : /^(ZIP|GZ|XZ|ZST|7Z|RAR|TAR)$/.test(t) ? 35 : /^(MP4|MKV|MOV|WEBM|MP3|FLAC|OGG|WAV)$/.test(t) ? 335 : /^(DOC|DOCX|ODT|TXT|MD)$/.test(t) ? 215 : /^(XLS|XLSX|ODS|CSV)$/.test(t) ? 140 : 195)
    }
    WidgetLabel { visible: b.read && b.list.length === 0; anchors.centerIn: parent; look: "caption"; text: (Config.widgets.folder ? Config.widgets.folder.replace(/\/+$/, "").split("/").pop() : "Downloads") + " has no files" }
    WidgetHead { id: head; anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad } glyph: "\u{F01DA}"; title: "Recent files"; tone: b.tone }
    Column {
        id: rows
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: Theme.spaceS }
        Repeater {
            model: b.list.slice(0, b.fits)
            WidgetRow {
                id: row
                required property var modelData
                width: rows.width; height: rows.height / b.fits
                label: "Open " + modelData.name
                onClicked: { Quickshell.execDetached(["xdg-open", modelData.path]); Widgets.close() }
                Rectangle {   // a page with the file's type, like the dock's Downloads
                    id: page
                    anchors { left: parent.left; leftMargin: Theme.spaceS - 2; verticalCenter: parent.verticalCenter }
                    width: Theme.iconLarge; height: Theme.iconLarge; radius: Theme.radius === 0 ? 0 : 8
                    color: b.hueOf(b.type(row.modelData.name))
                    Text { anchors.centerIn: parent; text: b.type(row.modelData.name) || "\u{F0214}"; color: Theme.base; font { family: b.type(row.modelData.name) ? Theme.font : Theme.iconFont; pixelSize: b.type(row.modelData.name) ? Theme.fontBadge : Theme.glyph; weight: Font.Bold } }
                }
                Column {
                    anchors { left: page.right; leftMargin: Theme.spaceM; right: parent.right; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                    WidgetLabel { width: parent.width; text: row.modelData.name; elide: Text.ElideMiddle }
                    WidgetLabel { look: "caption"; text: ClaudeCode.age(row.modelData.time / 1000).replace(/^now$/, "Just now").replace(/(\d) (min|h|d)$/, "$1 $2 ago") + ", " + Clipboard.sizeText(row.modelData.size) }
                }
            }
        }
    }
}
