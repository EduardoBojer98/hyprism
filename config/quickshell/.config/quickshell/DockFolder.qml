import QtQuick
import Quickshell.Io

// The base of the dock's Trash and Downloads (dock/): a script's lines, read every few seconds while the widget is on the dock.
DockBody {
    id: folder
    property string script: ""
    property var lines: []
    function refresh() { reader.running = true }
    Timer { running: true; interval: 5000; repeat: true; triggeredOnStart: true; onTriggered: folder.refresh() }
    Process {
        id: reader
        command: ["sh", "-c", folder.script]
        stdout: StdioCollector { onStreamFinished: folder.lines = text.split("\n") }
    }
}
