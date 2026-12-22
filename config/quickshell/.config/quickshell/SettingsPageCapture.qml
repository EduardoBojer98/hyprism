import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Screenshots and recordings: ~/.local/bin/screenshot and record read Config.capture. Print opens the capture bar.
ColumnLayout {
    id: page
    spacing: 20
    // a folder of your own, from the file dialog
    property string picking: ""
    Process {
        id: picker
        command: ["zenity", "--file-selection", "--directory", "--title=Save to", "--filename=" + String(Config.capture[page.picking || "folder"]).replace(/^~/, Quickshell.env("HOME")) + "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim(), home = Quickshell.env("HOME")
                if (p.startsWith("/")) Config.set("capture", page.picking, p === home || p.startsWith(home + "/") ? "~" + p.slice(home.length) : p)
            }
        }
    }
    component Folder: Dropdown {
        property string key
        property var known: []       // [path, label]
        width: 240
        accessibleName: "Folder"
        options: known.map(k => k[1]).concat(["Choose a folder…"])
        current: known.find(k => k[0] === Config.capture[key])?.[1] ?? String(Config.capture[key]).replace(/^~\//, "").split("/").join(" › ")
        onPicked: v => { const k = known.find(k => k[1] === v); if (k) Config.set("capture", key, k[0]); else { page.picking = key; picker.running = true } }
    }
    readonly property var names: [["Screenshot_%F_%H-%M-%S", "Screenshot_2026-12-31_18-30-00"], ["%F %H.%M.%S", "2026-12-31 18.30.00"], ["%d.%m.%Y %H.%M.%S", "31.12.2026 18.30.00"]]

    SettingGroup {
        title: "Screenshots"
        SettingRow {
            label: "After taking one"
            hint: "Annotate opens the editor (arrows, text, highlight, blur); Enter copies, Ctrl+S saves"
            ConfigChoice { section: "capture"; key: "after"; values: ["edit", "copy", "save"]; labels: ["Annotate", "Copy", "Save and copy"] }
        }
        SettingRow {
            label: "Save to"
            saves: ["capture.folder"]
            Folder { key: "folder"; known: [["~/Pictures/Screenshots", "Pictures › Screenshots"], ["~/Pictures", "Pictures"], ["~/Desktop", "Desktop"]] }
        }
        SettingRow {
            label: "File type"
            hint: "PNG is exact; JPG and WebP are smaller, good for sending"
            ConfigChoice { section: "capture"; key: "format"; values: ["png", "jpg", "webp"]; labels: ["PNG", "JPG", "WebP"] }
        }
        SettingRow {
            label: "File name"
            saves: ["capture.name"]
            Dropdown {
                width: 270
                accessibleName: "File name"
                options: page.names.map(n => n[1])
                current: page.names.find(n => n[0] === Config.capture.name)?.[1] ?? Config.capture.name
                onPicked: v => Config.set("capture", "name", page.names.find(n => n[1] === v)[0])
            }
        }
        SettingRow {
            label: "Wait before a full-screen picture"
            hint: "Time to open a menu first"
            ConfigChoice { section: "capture"; key: "delay"; values: [0, 3, 5, 10]; labels: ["No wait", "3 s", "5 s", "10 s"] }
        }
        SettingRow {
            label: "Show a notification"
            hint: "With the picture; click it to open the folder"
            ConfigToggle { section: "capture"; key: "notify" }
        }
    }

    SettingGroup {
        title: "Recordings"
        SettingRow {
            label: "Sound"
            ConfigChoice { section: "capture"; key: "audio"; values: ["none", "desktop", "mic"]; labels: ["None", "Computer sound", "Microphone"] }
        }
        SettingRow {
            label: "Save to"
            saves: ["capture.recordFolder"]
            Folder { key: "recordFolder"; known: [["~/Videos/Recordings", "Videos › Recordings"], ["~/Videos", "Videos"]] }
        }
        SettingRow {
            label: "Quality"
            hint: "Small is good for sending; High for editing later"
            ConfigChoice { section: "capture"; key: "quality"; values: ["small", "normal", "high"]; labels: ["Small", "Normal", "High"] }
        }
        SettingRow {
            label: "Smoothness"
            hint: "Pictures per second. Automatic records each change on the screen"
            ConfigChoice { section: "capture"; key: "fps"; values: [0, 30, 60]; labels: ["Automatic", "30", "60"] }
        }
    }

    ResetGroup { sections: ["capture"] }
}
