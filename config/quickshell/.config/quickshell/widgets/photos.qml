import QtQuick
import Quickshell.Io
import qs

// Photos: a picture from your folder (Settings > Widgets, else Pictures), another one every ten minutes or at a click.
WidgetBody {
    id: b
    property var list: []
    property int at: 0
    property bool read: false
    property bool second: false            // which of the two pictures is in front
    full: list.length > 0
    opens: list.length > 1 ? "Show another picture" : list.length === 0 && read ? "Choose a folder" : ""
    function go() { if (list.length) next(); else { Widgets.close(); SettingsApp.show("widgets"); SettingsApp.landOn("Folders") } }
    function next() { if (list.length) { at = (at + 1) % list.length; put() } }
    function put() { const back = second ? one : two; back.source = "file://" + list[at].split("/").map(encodeURIComponent).join("/") }
    onLiveChanged: if (live && !list.length) reader.running = true
    Component.onCompleted: if (live) reader.running = true
    Connections { target: Config.widgets; function onPhotosChanged() { reader.running = false; reader.running = true } }
    Timer { running: b.live && b.list.length > 1; interval: 600000; repeat: true; onTriggered: b.next() }
    Process {   // in a random order; two folders deep, the way cameras sort them
        id: reader
        command: ["sh", "-c", 'd=$1; case $d in "~"*) d=$HOME${d#"~"} ;; esac; [ -n "$d" ] || d=$(xdg-user-dir PICTURES 2>/dev/null) || d=$HOME/Pictures; find -L "$d" -maxdepth 3 -type f ! -path "*/.*" \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) 2>/dev/null | shuf -n 200', "photos", Config.widgets.photos]
        stdout: StdioCollector { onStreamFinished: { b.list = text.split("\n").filter(l => l); b.at = 0; b.read = true; if (b.list.length) b.put() } }
    }
    component Picture: Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        sourceSize { width: b.width * 2; height: b.height * 2 }
        asynchronous: true
        autoTransform: true
        Behavior on opacity { NumberAnimation { duration: Theme.pulse } }
    }
    Picture { id: one; visible: b.list.length > 0; opacity: b.second ? 1 : 0; onStatusChanged: if (status === Image.Ready && !b.second) b.second = true }
    Picture { id: two; visible: b.list.length > 0; opacity: b.second ? 0 : 1; onStatusChanged: if (status === Image.Ready && b.second) b.second = false }
    Column {
        visible: b.read && b.list.length === 0
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: b.pad }
        spacing: Theme.spaceXs
        Text { text: "\u{F02E9}"; color: b.tone; font { family: Theme.iconFont; pixelSize: Theme.iconLarge } }
        WidgetLabel { width: parent.width; look: "title"; text: "No pictures" }
        WidgetLabel { width: parent.width; look: "caption"; wrapMode: Text.Wrap; text: "Click to choose the folder." }
    }
}
