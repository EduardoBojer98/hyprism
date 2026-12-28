pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Hyprism's own words in another language: lang/<id>.json maps the English text to its translation ("_name" is what
// Settings lists). Shared components (rows, groups, buttons, choices, tiles, menus) pass what they show through t(), so
// a page writes plain English and `label === "…"` keeps working. What has no translation stays English.
// shortcut: only whole fixed texts, not sentences with a value in them; give those a pattern when a language needs them.
Singleton {
    id: root
    readonly property string lang: Config.language.shell
    property var words: ({})
    property var list: []          // [{ id: "sr@latin", name: "Srpski (delimično)" }]

    function t(text) { const w = words[text]; return typeof w === "string" ? w : text ?? "" }

    onLangChanged: if (lang === "") words = {}
    FileView {
        path: root.lang !== "" ? Quickshell.shellPath("lang/" + root.lang.replace(/[^\w@-]/g, "") + ".json") : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.words = JSON.parse(text()) } catch (e) { console.warn("lang/" + root.lang + ".json: " + e) } }
        onLoadFailed: root.words = {}
    }
    Process {
        running: true
        command: ["sh", "-c", "cd \"$1\" && grep -oH '\"_name\": *\"[^\"]*\"' *.json", "sh", Quickshell.shellPath("lang")]
        stdout: StdioCollector {
            onStreamFinished: root.list = text.trim().split("\n").map(l => /^(.+)\.json:"_name": *"(.*)"$/.exec(l)).filter(m => m).map(m => ({ id: m[1], name: m[2] }))
        }
    }
}
