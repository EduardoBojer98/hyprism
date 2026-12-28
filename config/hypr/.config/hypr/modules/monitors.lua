-- Monitor layout comes from settings/displays.lua, which the Settings app writes.
-- DISPLAYS and apply_displays() are global so the Settings app and ~/.local/bin/panel can change
-- things at runtime with `hyprctl eval`.

-- No file yet (fresh install): every screen at its preferred mode until Settings saves a layout.
local ok, saved = pcall(require, "settings.displays")
DISPLAYS = ok and type(saved) == "table" and saved or {}

-- A monitor shared with another computer (~/.local/bin/monswitch): while the other computer has it, it
-- mirrors a screen here so it keeps a signal. monswitch writes settings/shared.lua at the hand-off and
-- removes it after; it is read here so the hand-off survives a reload or anything re-applying these rules.
local sok, shared = pcall(require, "settings.shared")
SHARED = sok and type(shared) == "table" and shared or nil
-- a list, one entry per monitor handed over; a file from before several could be shared holds one entry itself
if SHARED and SHARED.output then SHARED = { SHARED } end
-- name: a connector, or "desc:<description>" for a screen Hyprland no longer lists (it is mirroring)
local function handed(name)
    for _, s in ipairs(SHARED or {}) do
        if s.output == name or (s.description and s.description ~= "" and name == "desc:" .. s.description) then return s end
    end
end

-- Saved layouts are keyed by a screen's description ("make model serial"), or by its connector name (HDMI-A-1)
-- when two screens share a description. Resolve a key to the connector now carrying it. get_monitors() leaves
-- out screens that are off or mirroring, so those fall back to Hyprland's own "desc:" selector (a key with a
-- space is a description; a plain word is a connector, which may simply be unplugged).
local function resolve(key)
    if key == nil or key == "" then return key end
    for _, m in ipairs(hl.get_monitors()) do
        if m.name == key or (m.description ~= "" and m.description == key) then return m.name end
    end
    return key:find("[^%w%-_.]") and ("desc:" .. key) or key
end

-- the key in DISPLAYS for a connector (by its name, or by the description of the screen on it)
local function key_of(name)
    if DISPLAYS[name] then return name end
    for _, m in ipairs(hl.get_monitors()) do
        if m.name == name and m.description ~= "" and DISPLAYS[m.description] then return m.description end
    end
    return name
end

-- a connector key (HDMI-A-1) whose screen is also saved under its description: a stale duplicate, left over from
-- a moment the screen reported no description. Applying both would give one screen two conflicting rules.
local function stale(key)
    for _, m in ipairs(hl.get_monitors()) do
        if m.name == key and m.description ~= "" and m.description ~= key and DISPLAYS[m.description] then return true end
    end
    return false
end

-- Options live under DISPLAYS._options (Settings > Displays > Advanced); each falls back to the old behaviour.
local function option(key, default)
    local o = (type(DISPLAYS._options) == "table" and DISPLAYS._options or {})[key] -- a saved false stays false
    if o == nil then return default end
    return o
end

-- adaptive sync for every screen (0 off, 1 on, 2 fullscreen), and for one: its own choice, else that
local function vrr_all() return ({ off = 0, on = 1, fullscreen = 2 })[option("vrr", "off")] or 0 end
local function vrr_of(key) return (DISPLAYS[key] or {}).vrr or vrr_all() end

local function monitor(key, overrides)
    local name = resolve(key)
    -- mirror, disabled and vrr are always said: Hyprland keeps an earlier value (a hand-off, a Mirror setting) otherwise
    local spec = { output = name, mode = "preferred", position = "auto", scale = "auto", mirror = "", disabled = false, vrr = vrr_of(key) }
    for k, v in pairs(DISPLAYS[key] or {}) do spec[k] = v end
    for k, v in pairs(overrides or {}) do spec[k] = v end
    -- Hyprland (0.57) skips a rule that differs only in vrr: an invisible brightness step per vrr value makes it count
    spec.sdrbrightness = 1 + spec.vrr * 1e-6
    spec.mirror = resolve(spec.mirror)
    local s = handed(name)
    if s then
        spec = { output = s.output, mode = s.mode, position = "auto", scale = 1, mirror = s.mirror, disabled = false }
        HANDED = HANDED or {}
        HANDED[s.output] = true
    end
    hl.monitor(spec)
end

-- A screen that stops mirroring isn't announced to apps again (no bar, no dock, no screenshots there), and a
-- reload doesn't even end the mirror. get_monitors() leaves a mirroring screen out, so a moment after applying,
-- every screen that should be its own but is missing is switched off and on once (an unplugged one: harmless).
local function reannounce()
    hl.config({ misc = { vrr = vrr_all() } }) -- the rules are live now: setting this makes Hyprland read their vrr
    local shown = {}
    for _, m in ipairs(hl.get_monitors()) do shown[m.name] = true end
    local names = {}
    for key, d in pairs(DISPLAYS) do
        if key:sub(1, 1) ~= "_" and not stale(key) and not d.disabled and (d.mirror or "") == "" then names[key] = true end
    end
    for name in pairs(HANDED or {}) do names[name] = true end -- shared monitors, when they aren't in the saved layout
    for key in pairs(names) do
        local name = resolve(key)
        if not shown[name] and not handed(name) then
            hl.monitor({ output = name, disabled = true })
            monitor(key)
        end
    end
end

function apply_displays()
    for name in pairs(DISPLAYS) do
        if name:sub(1, 1) ~= "_" and not stale(name) then monitor(name) end
    end
    for _, s in ipairs(SHARED or {}) do
        if not DISPLAYS[key_of(s.output)] then monitor(s.output) end
    end
    -- any other screen: beside the others (Settings > Displays > New screens), or showing the laptop panel's picture
    local new = option("newScreen", "right")
    local fallback = { output = "", mode = option("preferHighRefresh", true) and "highres" or "preferred", scale = "auto",
                       position = ({ right = "auto-right", left = "auto-left", above = "auto-up", below = "auto-down" })[new] or "auto" }
    if new == "mirror" and HW.display.internal and HW.display.internal ~= "" then fallback.mirror = HW.display.internal end
    hl.monitor(fallback)
    -- the main screen (Settings > Displays): the pointer starts there; workspace 1 too (below, at load)
    local main = option("main", "")
    hl.config({
        cursor = { default_monitor = main ~= "" and resolve(main) or "" },
        misc = { vrr = vrr_all() },
        -- Auto HDR switches an HDMI screen's colour space on fullscreen video, which can blank some screens
        -- for a few seconds; off keeps the signal the same in and out of fullscreen.
        render = { cm_auto_hdr = option("autoHdr", false) and 1 or 0,
                   -- Some screens treat a changed content type as a source change and go black briefly.
                   send_content_type = option("sendContentType", false) },
        -- X11 apps draw at real pixels instead of being stretched by the scale (stretching blurs their text).
        xwayland = { force_zero_scaling = option("xwaylandNativeScale", true) },
    })
    hl.timer(reannounce, { timeout = 600, type = "oneshot" })
end

-- Laptop panel rotation for tablet mode: hyprctl eval 'laptop_panel(1)' (0 normal … 3 = 270°).
-- Touchscreen and stylus rotate with it.
function laptop_panel(transform)
    local panel = HW.display.internal
    if not panel or panel == "" then return end -- a desktop has no panel to turn
    local key = key_of(panel)
    if DISPLAYS[key] then DISPLAYS[key].transform = transform end
    monitor(key, { transform = transform })
    hl.config({ input = { touchdevice = { transform = transform }, tablet = { transform = transform } } })
end

apply_displays()

-- Workspaces (Settings > Displays > Workspaces writes settings/workspaces.lua):
--   dynamic  made when needed on the screen you're working on, gone when empty
--   fixed    1..count always there, each on the screen it was given (none given = the screen you're on)
--   starts   in both: the workspace a screen shows at login and when it is plugged in
-- What you gave a screen counts only while it is connected: unplugged, its workspaces are ordinary ones.
local wok, wsaved = pcall(require, "settings.workspaces")
WORKSPACES = wok and type(wsaved) == "table" and wsaved or { mode = "dynamic" }
local function selector(key) return key:find("[^%w%-_.]") and ("desc:" .. key) or key end -- a description follows the screen to any port
local starts, claimed = {}, {} -- screen -> the workspace it starts on, and the other way round
for key, n in pairs(type(WORKSPACES.starts) == "table" and WORKSPACES.starts or {}) do
    n = tonumber(n)
    if n and key ~= "" then starts[key], claimed[n] = n, key end
end
local shows = starts -- what each screen really starts on
-- Send connected screens to the workspace they start on, and stay on the screen you were on: all of them
-- (Settings > Workspaces > Show them now), or those in `only`
function show_starts(only)
    local here = hl.get_active_monitor()
    for _, m in ipairs(hl.get_monitors()) do
        local key = shows[m.description] and m.description or m.name
        if shows[key] and (not only or only[key]) then
            hl.dispatch(hl.dsp.focus({ monitor = m.name }))
            hl.dispatch(hl.dsp.focus({ workspace = tostring(shows[key]), on_current_monitor = true }))
        end
    end
    if here then hl.dispatch(hl.dsp.focus({ monitor = here.name })) end
end
if WORKSPACES.mode == "fixed" then
    shows = {}
    local count, given = math.min(tonumber(WORKSPACES.count) or 10, 10), type(WORKSPACES.screens) == "table" and WORKSPACES.screens or {}
    local home, lowest, rules = {}, {}, {}
    for i = 1, count do
        local key = given[tostring(i)] or claimed[i]
        if type(key) == "string" and key ~= "" then home[i], lowest[key] = key, lowest[key] or i end
    end
    for i = 1, count do
        local key, rule = home[i], { workspace = tostring(i), persistent = true }
        if key then
            local start = starts[key]
            rule.monitor = selector(key)
            if i == (home[start or 0] == key and start or lowest[key]) then rule.default, shows[key] = true, i end -- none chosen: its lowest
        end
        local made = hl.workspace_rule(rule)
        if key then rules[#rules + 1] = { key = key, rule = made } end
    end
    -- Hyprland would keep an unplugged screen's workspaces on another one for good: let them go until it is back
    local function follow()
        hl.timer(function()
            local there, back = {}, {}
            for _, m in ipairs(hl.get_monitors()) do there[m.name], there[m.description] = true, true end
            for _, r in ipairs(rules) do
                local on = there[r.key] == true
                if on and r.away then back[r.key] = true end
                r.away = not on
                r.rule:set_enabled(on)
            end
            if next(back) then show_starts(back) end -- its rules were off when it came back, so Hyprland picked one itself
        end, { timeout = 200, type = "oneshot" })
    end
    hl.on("monitor.added", follow)
    hl.on("monitor.removed", follow)
else
    local started = {}
    for key, n in pairs(starts) do
        hl.workspace_rule({ workspace = tostring(n), monitor = selector(key), default = true })
        started[resolve(key)] = true
    end
    -- Not chosen: the main screen (Settings > Displays) starts on workspace 1 and the first other screen on 2; with no
    -- main one, a laptop with another screen: the laptop. (Screens plugged in later take the next free workspace.)
    local panel, others = HW.display.internal, HW.display.external or {}
    local main = option("main", "")
    if main ~= "" then
        panel, others = resolve(main), {}
        for _, m in ipairs(hl.get_monitors()) do
            if m.name ~= panel then others[#others + 1] = m.name end
        end
    end
    if panel and panel ~= "" and others[1] then
        if not claimed[1] and not started[panel] then hl.workspace_rule({ workspace = "1", monitor = panel, default = true }) end
        if not claimed[2] and not started[others[1]] then hl.workspace_rule({ workspace = "2", monitor = others[1], default = true }) end
    end
end
