-- Settings for plugins that ~/.local/bin/hypr-plugins builds and loads after Hyprland starts.
-- A plugin's options and Lua functions only exist once it is loaded, so everything here waits in
-- setup_plugins(): it runs now (a config reload, the plugins already loaded) and again from
-- hypr-plugins right after it loads them, and from apply_windows() when Settings changes.

-- Apps that draw their own minimise / maximise / close buttons, and overlays that must stay bare
local OWN_BUTTONS = "(?i)^(google-chrome.*|chromium.*|com\\.anthropic\\.claude|firefox|org\\.quickshell|code|com\\.microsoft\\.vscode|onlyoffice|org\\.gnome\\..*)$"
local BARE_TITLES = "^(Picture-in-Picture|)$"

-- Buttons and rules are added once per Lua state: a config reload makes a new state and also clears hyprbars'
-- buttons. hyprbars can't change or remove a button, so when the look below changes, a reload draws them anew.
local added = nil   -- the look the buttons were added with

-- The bar's height: Settings > Windows > Title bar size, or the theme's (THEME.bar_height, from its density)
local function bar_height()
    local w = WINDOWS or {}
    return ({ small = 28, medium = 32, large = 38 })[w.titleBarSize] or THEME.bar_height or 32
end

-- The button styles (Settings > Window Look > Title bars draws the same: SettingsPageWindowlook.qml titleStyles).
-- size and gap in px; disc: the alpha of a round plate in the text colour, "" for none; colours: a disc each
local STYLES = {
    soft  = { size = 20, gap = 7, disc = "1f" },
    lines = { size = 20, gap = 9, disc = "" },
    quiet = { size = 20, gap = 9, disc = "", hover = true },   -- lines, only while the pointer is on the bar
    dots  = { size = 14, gap = 8, colours = { "ff5f57", "28c840", "febc2e", "8e8e93" } },   -- the sign shows on hover
}

-- the bar's colour: solid, tinted with the accent, or glass over the blurred desktop
local function bar_colour(fill)
    local base = THEME.bar:sub(1, 6)
    if fill == "glass" then return base .. "a6" end
    if fill ~= "tint" then return base .. "ff" end
    local out = ""
    for i = 1, 5, 2 do
        local b, a = tonumber(base:sub(i, i + 1), 16), tonumber(THEME.accent:sub(i, i + 1), 16)
        out = out .. string.format("%02x", math.floor(b + (a - b) * 0.16 + 0.5))
    end
    return out .. "ff"
end

-- The title's colour, focused and not, as window rules: hyprbars redraws a title only when its rule colour
-- changes (a new plugin:hyprbars:col.text waits for the next title change). Hyprland can't delete a rule, so
-- the old pair is switched off, and a new pair is made only when the colours change.
local title_rules, title_key = {}, nil
local function title_colours()
    local key = THEME.bar_text .. THEME.bar_text_dim
    if key == title_key then return end
    for _, r in ipairs(title_rules) do r:set_enabled(false) end
    title_key = key
    local n = #title_rules
    title_rules = {
        hl.window_rule({ name = "hyprbars-title-" .. n, match = { class = ".*" }, ["hyprbars:title_color"] = "rgba(" .. THEME.bar_text_dim .. ")" }),
        -- later rules win: the focused window's title in the full text colour
        hl.window_rule({ name = "hyprbars-title-focus-" .. n, match = { class = ".*", focus = true }, ["hyprbars:title_color"] = "rgba(" .. THEME.bar_text .. ")" }),
    }
end

function setup_plugins()
    local bars = hl.plugin.hyprbars
    if not bars then return end   -- not loaded (yet)

    local w = WINDOWS or {}
    local on = w.titleBars ~= false
    local height = bar_height()
    local style = STYLES[w.titleStyle] or STYLES.soft
    local ink = THEME.bar_text:sub(1, 6)
    -- the bar, its title and the unfocused windows' buttons follow the theme live (look.lua apply_theme calls this)
    hl.config({ plugin = { hyprbars = {
        enabled = on,
        bar_height = height,
        bar_color = "rgba(" .. bar_colour(w.titleFill) .. ")",
        ["col.text"] = "rgba(" .. THEME.bar_text .. ")",
        -- all zero means "as focused": the styles without a disc have none to dim
        inactive_button_color = "rgba(" .. (style.colours and ink .. "33" or style.disc ~= "" and ink .. "12" or "00000000") .. ")",
        bar_text_font = THEME.bar_font,
        bar_text_size = height <= 28 and 10 or height <= 34 and 11 or 12,   -- Settings > Window Look previews the same
        bar_text_weight = 600,
        bar_title_enabled = w.titleAlign ~= "off",
        bar_text_align = w.titleAlign == "left" and "left" or "center",
        bar_blur = w.titleFill == "glass",   -- only when see-through: a blur nobody sees still costs the GPU
        bar_part_of_window = true,
        bar_precedence_over_border = true,
        bar_buttons_alignment = w.titleButtons == "left" and "left" or "right",
        bar_padding = 12,
        bar_button_padding = style.gap,
        icon_on_hover = style.colours ~= nil,
        buttons_on_hover = style.hover == true,
        on_double_click = [[hyprctl eval 'maximise_button()']],
    } } })
    title_colours()

    -- a button keeps the colours it was added with: the dots' own, or the text colour for the drawn signs
    local look = (w.titleStyle or "soft") .. (style.colours and "" or ink)
    if added == look then return end
    if added then   -- the shell writes the settings file just after this call, and the reload reads it
        added = look   -- one reload per change
        hl.exec_cmd("sleep 0.5; hyprctl reload")
        return
    end
    added = look
    -- from the aligned edge inwards in the order added (close outermost); signs from the Nerd Font
    for i, b in ipairs({
        { "\u{F0156}", "hyprctl dispatch 'hl.dsp.window.close()'" },
        { "\u{F05AF}", [[hyprctl eval 'maximise_button()']] },
        { "\u{F05B0}", [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:minimized", follow = false })']] },
        -- the window menu (Quickshell WindowMenu.qml): snap layouts, other screen or desktop, float, opacity
        { "\u{F01D8}", "qs ipc call windowmenu open" },
    }) do
        bars.add_button({
            bg_color = "rgba(" .. (style.colours and style.colours[i] .. "ff" or style.disc ~= "" and ink .. style.disc or "00000000") .. ")",
            fg_color = "rgba(" .. (style.colours and "1e1e1ecc" or ink .. "ff") .. ")",
            size = style.size, icon = b[1], action = b[2],
        })
    end

    hl.window_rule({ name = "hyprbars-own-buttons", match = { class = OWN_BUTTONS }, ["hyprbars:no_bar"] = true })
    hl.window_rule({ name = "hyprbars-bare-titles", match = { title = BARE_TITLES }, ["hyprbars:no_bar"] = true })
end

-- For the window menu (Quickshell WindowMenu.qml): whether bars are drawn and which windows skip
-- them, so it can leave room for a bar when it snaps a window into place
function title_bar_info()
    local on = hl.plugin.hyprbars ~= nil and (WINDOWS == nil or WINDOWS.titleBars ~= false)
    return string.format('{"on":%s,"height":%d,"skipClass":%q,"skipTitle":%q}', tostring(on), bar_height(), OWN_BUTTONS, BARE_TITLES)
end

setup_plugins()
