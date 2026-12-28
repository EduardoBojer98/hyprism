pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import QtQml.Models

// The installed fonts and yours (~/.local/bin/fonts), for Settings > Fonts. Qt reads the font folders once, when the
// shell starts, so a font added since then is loaded here by hand and works at once.
Singleton {
    id: root
    property var list: []          // [{ family, own, files, latin }]
    property var fresh: []         // files added since the shell started
    property string status: ""     // what the last add or remove did
    readonly property bool busy: picker.running || change.running

    function reload() { lister.running = false; lister.running = true }
    function pick(folder) {
        picker.command = ["zenity", "--file-selection", "--title=Add fonts", "--filename=" + Quickshell.env("HOME") + "/Downloads/"]
            .concat(folder ? ["--directory"] : ["--multiple", "--separator=\n", "--file-filter=Fonts and archives | *.ttf *.otf *.ttc *.otc *.TTF *.OTF *.zip *.tar.gz *.tar.xz"])
        picker.running = true
    }
    function add(paths) { change.adding = true; change.command = ["fonts", "add"].concat(paths); change.running = true }
    function remove(family) {
        change.adding = false
        change.family = family
        change.command = ["fonts", "remove", family]
        change.running = true
    }

    Instantiator {
        model: root.fresh
        FontLoader { required property string modelData; source: "file://" + modelData.split("/").map(encodeURIComponent).join("/") }
    }
    Process {
        id: lister
        command: ["fonts", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.list = text.split("\n").filter(l => l).map(l => l.split("\t"))
                .map(f => ({ family: f[0], own: f[1] === "own", files: Number(f[2]), latin: f[3] === "latin" }))
        }
    }
    Process {
        id: picker
        stdout: StdioCollector { onStreamFinished: { const p = text.split("\n").filter(l => l); if (p.length) root.add(p) } }
    }
    Process {
        id: change
        property bool adding: true
        property string family: ""
        stdout: StdioCollector { id: out }
        stderr: StdioCollector { id: err }
        onExited: code => {
            if (code !== 0) root.status = err.text.trim().replace(/^fonts: /, "") || "That didn't work"
            else if (adding) {
                const rows = out.text.trim().split("\n").map(l => l.split("\t")), names = Array.from(new Set(rows.map(r => r[0])))
                root.fresh = Array.from(new Set(root.fresh.concat(rows.map(r => r[1]))))
                root.status = "Added " + names.join(", ")
            } else {
                if (Theme.font === family) Themes.adjust("font", undefined)
                root.status = family + " is in the Trash"
            }
            root.reload()
        }
    }
    IpcHandler {
        target: "fonts"
        function add(path: string): void { root.add([path]) }
        function remove(family: string): void { root.remove(family) }
        function use(family: string): string { return Themes.adjust("font", family) }
        function status(): string { return root.status }
    }
}
