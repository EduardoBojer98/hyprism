-- How windows look, set by the active theme (Quickshell Themes.qml). ThemeSync writes the theme's
-- Hyprland values to settings/theme.lua and calls apply_theme() live with hyprctl eval. The
-- defaults below are Lumen's, for the first login before the shell has run.
local ok, saved = pcall(require, "settings.theme")
THEME = ok and type(saved) == "table" and saved or {}
local defaults = {
    theme = "lumen", gaps_in = 6, gaps_out = 12, border_size = 1, rounding = 20,
    active = { "3fd69a80" }, border_loop = false, border_speed = 5, inactive = "2c2c2e99",
    shadow = "soft", blur = true, blur_strength = "medium", motion = "spring", accent = "3fd69a", accent2 = "5fcfe0",
    border_angle = 45, glow = "",
    -- title bars (plugins.lua): Lumen's surface, text, and secondary text; height from its density
    bar = "141416ff", bar_text = "f5f5f7ff", bar_text_dim = "aeaeb2ff",
    bar_font = "Inter", bar_height = 32,
    see_through = false, dock_frosted = false,   -- which of the shell's layers need blur (rules.lua)
}
for k, v in pairs(defaults) do if THEME[k] == nil then THEME[k] = v end end

-- Shadows by name:
--   none   flat (Monolith, Console, Atlas)
--   soft   wide and soft: floating depth without a dark halo (Lumen)
--   paper  short and light, like a sheet on a desk (no theme by default; Settings > Themes > Adjust)
--   hard   a solid offset block in the accent, no blur (Poster)
local SHADOWS = {
    none  = { enabled = false },
    soft  = { enabled = true, range = 28, render_power = 3, offset = "0 8", color = 0x55000000, color_inactive = 0x22000000 },
    paper = { enabled = true, range = 10, render_power = 2, offset = "0 3", color = 0x22000000, color_inactive = 0x14000000 },
}

function apply_theme()
    local colors = {}
    for _, c in ipairs(THEME.active) do colors[#colors + 1] = "rgba(" .. c .. ")" end
    local shadow = SHADOWS[THEME.shadow]
        or { enabled = true, range = 1, render_power = 1, offset = "9 9", sharp = true,
             color = "rgba(" .. THEME.accent .. "ff)", color_inactive = "rgba(000000aa)" }
    -- the neon frame: a glow in its colour around the focused window only (Hyprland tints the active window's shadow)
    if THEME.glow ~= "" then
        shadow = { enabled = true, range = 18, render_power = 2, offset = "0 0", sharp = false,
                   color = "rgba(" .. THEME.glow .. "99)", color_inactive = "rgba(00000000)" }
    end
    -- Settings > Window Look > Blur strength: size and passes (each pass costs the GPU again)
    local blur = ({ light = { 4, 1 }, strong = { 12, 4 } })[THEME.blur_strength] or { 6, 2 }
    hl.config({
        general = {
            gaps_in = THEME.gaps_in, gaps_out = THEME.gaps_out, border_size = THEME.border_size,
            float_gaps = THEME.gaps_out,   -- a maximised floating window keeps the screen-edge gap, like a tiled one
            col = { active_border = { colors = colors, angle = THEME.border_angle }, inactive_border = "rgba(" .. THEME.inactive .. ")" },
        },
        decoration = {
            rounding = THEME.rounding,
            shadow = shadow,
            blur = { enabled = THEME.blur, size = blur[1], passes = blur[2] },
        },
    })
    apply_motion(THEME.motion)   -- modules/animations.lua
    if apply_layer_blur then apply_layer_blur() end   -- rules.lua, loaded after this
    if setup_plugins then setup_plugins() end   -- title bars in the theme's colours (plugins.lua, loaded after this)
end

hl.config({
    decoration = {
        rounding_power = 2.4,           -- squircle-like corners where a theme rounds them
        active_opacity = 1.0,
        blur = {
            noise      = 0.015,
            contrast   = 1.0,
            brightness = 1.0,
            vibrancy   = 0.24,
            popups     = true,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },
    -- xwayland, render and misc.vrr options: modules/monitors.lua (Settings > Displays > Advanced)
})
