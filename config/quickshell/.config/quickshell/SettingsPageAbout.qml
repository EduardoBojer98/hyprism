import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// About: this machine, the software on it and the optional parts of the setup.
ColumnLayout {
    id: page
    spacing: 20

    property var info: ({})

    Process {
        running: true
        command: ["sh", "-c",
            "echo \"host=$(cat /etc/hostname)\"; echo \"model=$(cat /sys/class/dmi/id/product_name)\"; "
            + "echo \"os=$(. /etc/os-release; echo $PRETTY_NAME)\"; echo \"kernel=$(uname -r)\"; "
            + "echo \"cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ //')\"; "
            + "echo \"ram=$(awk '/MemTotal/{printf \"%.0f GB\", $2 * 1024 / 1e9}' /proc/meminfo)\"; "
            + "echo \"disk=$(df -H / | awk 'NR==2{sub(/G$/, \" GB\", $3); sub(/G$/, \" GB\", $2); print $3\" of \"$2\" used\"}')\"; "
            + "echo \"nvidia=$(cat /sys/class/firmware-attributes/asus-armoury/attributes/dgpu_disable/current_value 2>/dev/null)\"; "
            + "echo \"hypr=$(hyprctl version -j | grep -oP '\\\"tag\\\":\\s*\\\"\\K[^\\\"]+')\"; "
            + "echo \"qs=$(qs --version 2>/dev/null | head -1 | cut -d' ' -f2)\"; "
            + "r=$(git -C \"$(dirname \"$(readlink -f \"$HOME/.config/quickshell/shell.qml\")\")\" rev-parse --show-toplevel) && echo \"setup=$(cat \"$r/VERSION\") ($(git -C \"$r\" rev-parse --short HEAD))\"; "
            + "echo \"repo=$(git -C \"$(dirname \"$(readlink -f \"$HOME/.config/quickshell/shell.qml\")\")\" rev-parse --show-toplevel 2>/dev/null)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.trim().split("\n")) { const i = l.indexOf("="); o[l.slice(0, i)] = l.slice(i + 1) }
                page.info = o
            }
        }
    }

    SettingGroup {
        title: "This computer"
        SettingRow { label: "Name"; Value { text: page.info.host ?? "" } }
        SettingRow { label: "Model"; Value { text: page.info.model ?? "" } }
        SettingRow { label: "Processor"; Value { text: page.info.cpu ?? "" } }
        SettingRow { label: "Memory"; Value { text: page.info.ram ?? "" } }
        SettingRow { label: "Storage"; Value { text: page.info.disk ?? "" } }
        SettingRow { visible: Machine.asus && Machine.nvidia; label: "NVIDIA GPU"; hint: "Switch it in ROG Control Center"; Value { text: page.info.nvidia === "1" ? "Off (saves battery)" : "On" } }
    }

    SettingGroup {
        title: "Software"
        SettingRow { label: "System"; Value { text: page.info.os ?? "" } }
        SettingRow { label: "Kernel"; Value { text: page.info.kernel ?? "" } }
        SettingRow { label: "Hyprland"; Value { text: page.info.hypr ?? "" } }
        SettingRow { label: "Quickshell"; Value { text: page.info.qs ?? "" } }
        SettingRow {
            label: "Hyprism"
            hint: "github.com/EduardoBojer98/hyprism"
            Value { text: page.info.setup ?? "" }
            PillButton { text: "Open folder"; onClicked: Quickshell.execDetached(["xdg-open", page.info.repo ?? ""]) }   // wherever the repo was cloned
        }
    }

    // ---- modules: the optional parts (./install.sh modules --json). Switching one runs the installer in a
    // terminal, because it installs packages and asks before system changes; "Check again" re-reads the list after.
    property var modules: []
    // hardware this computer doesn't have stays out of the list, unless you switched it yourself
    readonly property var shownModules: modules.filter(m => m.on || m.optional || m.detected || m.choice !== "")
    // short, beside the button; a choice that goes against what was found says so in the hint
    function moduleState(m) {
        if (m.choice !== "") return (m.choice === "true" ? "On" : "Off") + " (your choice)"
        return m.on ? "On" : "Off"
    }
    function moduleNote(m) {
        if (m.choice === "true" && !m.detected && !m.optional) return "Its hardware wasn't found on this computer. "
        if (m.choice === "false" && m.detected) return "This computer has the hardware. "
        return ""
    }
    Process {
        id: modulesRead
        running: true
        command: ["hyprism", "modules", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { page.modules = JSON.parse(text) } catch (e) { page.modules = [] } } }
    }

    SettingGroup {
        title: "Modules"
        visible: page.modules.length > 0
        SettingRow {
            label: "Optional parts and hardware support"
            hint: "Turning one on opens a terminal that installs it and asks before each system change. "
                + "Turning one off removes its config; its packages and system changes stay until an uninstall"
            PillButton { enabled: !modulesRead.running; text: "Check again"; onClicked: modulesRead.running = true }
        }
        Repeater {
            model: page.shownModules
            SettingRow {
                required property var modelData
                label: Machine.moduleName(modelData.name)
                hint: page.moduleNote(modelData) + modelData.summary
                Value { text: page.moduleState(modelData); color: modelData.on ? Theme.accent : Theme.subtext }
                PillButton {
                    enabled: !!page.info.repo
                    text: modelData.on ? "Turn off" : "Turn on"
                    Accessible.name: text + " " + Machine.moduleName(modelData.name)
                    // off only unlinks its files (packages and system changes stay; uninstall undoes those)
                    onClicked: page.inTerminal(modelData.on ? "./install.sh --without " + modelData.name + " --only links"
                                                            : "./install.sh --with " + modelData.name)
                }
            }
        }
    }

    function inTerminal(cmd) {
        Quickshell.execDetached(Actions.inTerminal(["sh", "-c", "cd \"$1\" && " + cmd + "; echo; read -p 'Press Enter to close' _", "sh", page.info.repo]))
    }

    component Value: Text {
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontSize }
    }
}
