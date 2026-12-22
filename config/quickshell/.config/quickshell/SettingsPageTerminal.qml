import Quickshell
import QtQuick
import QtQuick.Layouts

// Terminal: Ghostty's look (live) and fish's behaviour (new shells). An option you haven't
// picked follows the theme (theme.json term); ThemeSync writes ghostty/theme.conf and hyprism/fish.fish.
ColumnLayout {
    id: page
    spacing: 20

    readonly property bool follows: Config.appearance.terminal   // off: Ghostty's own defaults
    readonly property var look: Theme.current.term ?? {}

    SettingGroup {
        title: "Ghostty"
        TerminalPreview { Layout.fillWidth: true; Layout.margins: 12 }
        SettingRow {   // which terminal opens is an app choice; its look is here
            label: "Terminal app"
            hint: "Super+Enter opens " + Config.apps.terminal.split(" ")[0]
            PillButton { text: "Open Apps"; onClicked: SettingsApp.show("apps") }
        }
        SettingRow {
            label: "Theme colours"
            hint: "Ghostty takes the desktop's palette and font, live"
            ConfigToggle { section: "appearance"; key: "terminal" }
        }
        SettingRow {
            label: "Background"
            hint: "See-through lets the wallpaper show behind the text"
            ConfigChoice { section: "terminal"; key: "opacity"; own: page.follows ? (Theme.glassy ? "glass" : "solid") : "solid"; values: ["solid", "soft", "glass", "clear"]; labels: ["Solid", "Soft", "Glass", "Clear"] }
        }
        SettingRow {
            label: "Padding"
            hint: "Space between the window's edge and the text"
            ConfigChoice { section: "terminal"; key: "padding"; own: page.follows ? "normal" : "tight"; values: ["tight", "normal", "roomy"]; labels: ["Tight", "Normal", "Roomy"] }
        }
    }

    SettingGroup {
        title: "Cursor"
        SettingRow {
            label: "Shape"
            hint: "Live in every open terminal"
            ConfigChoice { section: "terminal"; key: "cursor"; own: page.follows ? page.look.cursorStyle ?? "block" : "block"; values: ["block", "bar", "underline", "block_hollow"]; labels: ["Block", "Bar", "Line", "Hollow"] }
        }
        SettingRow {
            label: "Blink"
            ConfigChoice { section: "terminal"; key: "blink"; own: page.follows && page.look.blink === false ? "off" : "on"; values: ["on", "off"]; labels: ["On", "Off"] }
        }
        SettingRow {
            label: "Animation"
            hint: Config.terminal.trail && !(Theme.motionLevel === "full") ? "Paused: Animations is not on Full"
                : "A smear when the cursor jumps, and the typing effect below. Keeps a focused terminal drawing every frame; off on battery"
            ConfigToggle { section: "terminal"; key: "trail" }
        }
        SettingRow {
            label: "Typing effect"
            enabled: Config.terminal.trail
            opacity: enabled ? 1 : 0.5
            hint: ({ pulse: "A ring pops out of the cursor and fades",
                     sparks: "Sparks fly up from the cursor and fall back, a new pattern every key",
                     ghost: "The cursor leaves a sinking afterimage, a short wake behind your typing",
                     ripple: "A wave rolls out from the cursor and bends the text it crosses",
                     none: "Only the jump smear" })[Config.terminal.typing] ?? ""
            ConfigChoice { section: "terminal"; key: "typing"; values: ["pulse", "sparks", "ghost", "ripple", "none"]; labels: ["Pulse", "Sparks", "Ghost", "Ripple", "None"] }
        }
    }

    SettingGroup {
        title: "fish shell"
        SettingRow {
            label: "Transient prompt"
            hint: "Past prompts shrink to one symbol, so the scrollback shows commands and output. New terminals"
            ConfigToggle { section: "terminal"; key: "transientPrompt" }
        }
        SettingRow {
            label: "Greeting"
            hint: Config.terminal.greeting === "pokemon" ? "A random Pokémon beside the system summary, now and then a shiny one (pokemon-colorscripts)"
                : Config.terminal.greeting === "bonsai" ? "A bonsai tree grown fresh for every shell, holding a short fortune (cbonsai, fortune)"
                : "What a new shell prints first. Fastfetch: a system summary"
            ConfigChoice { section: "terminal"; key: "greeting"; values: ["default", "off", "fastfetch", "pokemon", "bonsai"]; labels: ["fish's", "Off", "Fastfetch", "Pokémon", "Bonsai"] }
        }
    }

    ResetGroup { sections: ["terminal"] }
}
