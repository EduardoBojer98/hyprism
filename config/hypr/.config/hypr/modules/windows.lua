-- How windows behave: layout, focus, inactive windows, moving and resizing and per-app rules.
-- Motion belongs to the theme (animations.lua presets, Settings > Themes > Motion).
-- Settings > Windows saves them in settings/windows.lua (Quickshell ThemeSync writes it and calls
-- apply_windows() live with `hyprctl eval`), so WINDOWS and apply_windows() are global.

-- Defaults for a fresh install, the same as the Settings app's (quickshell ConfigData.qml)
WINDOWS = { layout = "dwindle", newSplit = 0, smartSplit = false, masterNew = "slave", masterSide = "left",
            columnWidth = 0.5, masterSize = 0.55, alone = "normal", underFullscreen = 2, pointerIdle = 0, followSent = true,
            snapDistance = 10, followMouse = true, focusOnActivate = false, warpCursor = true,
            backAndForth = false, inactiveOpacity = 1, dimInactive = false, dimStrength = 0.2,
            resizeOnBorder = true, snap = false, hideCursorTyping = false, apps = {}, titleBars = true, titleStyle = "soft", titleFill = "solid", maxButton = "float",
            edgeSnap = true, floatAll = false }
local ok, saved = pcall(require, "settings.windows")
if ok and type(saved) == "table" then for k, v in pairs(saved) do WINDOWS[k] = v end end

-- Rules made from WINDOWS.apps; switched off before they are made again (Hyprland can't delete one)
local app_rules = {}
local alone_rules = {}   -- WINDOWS.alone = "edge": made once, then switched on and off

-- Where a floating window sat before it was tiled, so floating it again puts it back (float_toggle below)
local float_spot = {}

-- The maximise button: title bars (plugins.lua), a double click on one, and apps' own buttons (the minimize
-- plugin passes those on with the window's state). Settings > Windows > Maximise button: "float" switches
-- between tiled and floating: a floating window tiles beside the others, a tiled one floats back where it was
-- (centred the first time); "fill" fills the screen and back. Fullscreen is F11 / Super+F.
function maximise_button(addr, floating, fullscreen)
    local a = hl.get_active_window()
    if addr == nil then
        if not a then return end
        addr, floating, fullscreen = a.address, a.floating, a.fullscreen
    end
    if a and a.address ~= addr then a = nil end   -- an app's button on a window that isn't focused: no size to go by
    local win = "address:" .. addr
    if (fullscreen or 0) > 0 then   -- maximised or fullscreen: back to a normal window first, either mode
        hl.dispatch(hl.dsp.window.fullscreen({ action = "toggle", mode = fullscreen == 1 and "maximized" or "fullscreen", window = win }))
        return
    end
    if WINDOWS.maxButton == "fill" then   -- maximised, the next click brings it back
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = win }))
    elseif floating or float_spot[addr] then   -- tile it (its spot remembered), or float it back to that spot
        float_toggle(addr)
    else
        -- the size it had tiled, but never close to the whole screen: a window you can see around.
        -- Read before floating: `a` is live and floating gives it Hyprland's last floating size
        local m, sx, sy = a and a.monitor, a and a.size and a.size.x, a and a.size and a.size.y
        hl.dispatch(hl.dsp.window.float({ action = "enable", window = win }))
        if m and sx then
            local W, H = m.width / m.scale, m.height / m.scale
            hl.dispatch(hl.dsp.window.resize({ x = math.floor(math.min(sx, W * 0.7)), y = math.floor(math.min(sy, H * 0.75)), window = win }))
        end
        hl.dispatch(hl.dsp.window.center({ window = win }))
    end
end

-- Edge snap: a floating window dropped with the pointer on a screen's left or right outer edge tiles on that side
-- (snap_part below: it takes that half, the other windows share the rest); on the top edge it is maximised. The minimize
-- plugin calls snap_preview() while such a window is dragged near an edge (Quickshell SnapPreview.qml shows the
-- spot) and edge_snap() when it is dropped, with the pointer and the window's title bar height.
-- Settings > Windows > Snap to screen edges.
local SNAP_PARTS = { left = { 0, 0, 0.5, 1 }, right = { 0.5, 0, 0.5, 1 }, max = { 0, 0, 1, 1 } }

local function screen_size(m)
    local rot = m.transform % 2 == 1
    return (rot and m.height or m.width) / m.scale, (rot and m.width or m.height) / m.scale
end

-- the zone under the pointer and the window's box there ({x, y, w, h}, title bar included), or nil
local function snap_zone(x, y, bar)
    if not WINDOWS.edgeSnap then return nil end
    local m = hl.get_monitor_at({ x = x, y = y })
    if not m then return nil end
    local W, H = screen_size(m)
    -- an outer edge: no other screen just past it (the pointer stops there instead of crossing)
    local function outer(px, py)
        local o = hl.get_monitor_at({ x = px, y = py })
        local ow, oh = screen_size(o)
        return not (px >= o.x and px < o.x + ow and py >= o.y and py < o.y + oh)
    end
    local e = 3   -- on the edge
    local L = x <= m.x + e and outer(m.x - 4, y)
    local R = x >= m.x + W - 1 - e and outer(m.x + W + 4, y)
    local T = y <= m.y + e and outer(x, m.y - 4)
    local name = L and "left" or R and "right" or T and "max" or nil
    if not name then return nil end
    -- that part of the free area with the theme's gaps, the same as the window menu's Snap (WindowMenu.qml)
    local p, r, g, gi = SNAP_PARTS[name], m.reserved, THEME.gaps_out or 0, THEME.gaps_in or 0
    local ax, ay = m.x + r.left + g, m.y + r.top + g
    local aw, ah = W - r.left - r.right - 2 * g, H - r.top - r.bottom - 2 * g
    local x0 = ax + p[1] * aw + (p[1] > 0 and gi or 0)
    local x1 = ax + (p[1] + p[3]) * aw - (p[1] + p[3] < 0.999 and gi or 0)
    local y0 = ay + p[2] * ah + (p[2] > 0 and gi or 0)
    local y1 = ay + (p[2] + p[4]) * ah - (p[2] + p[4] < 0.999 and gi or 0)
    return name, { x = math.floor(x0), y = math.floor(y0), w = math.floor(x1 - x0), h = math.floor(y1 - y0) }
end

local preview_shown = nil
local function show_preview(name, box)
    local key = name and string.format("%d %d %d %d", box.x, box.y, box.w, box.h) or nil
    if key == preview_shown then return end
    preview_shown = key
    hl.exec_cmd(key and ("qs ipc call snappreview place " .. key) or "qs ipc call snappreview clear")
end

function snap_preview(x, y, bar)
    show_preview(snap_zone(x, y, bar))
end

function edge_snap(addr, x, y, bar)
    show_preview(nil)
    local name, box = snap_zone(x, y, bar)
    if not name then return end
    local win = "address:" .. addr
    if name == "max" then
        hl.dispatch(hl.dsp.window.center({ window = win }))   -- so it comes back centred, not under the bar
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = win }))
        return
    end
    -- a side tiles it the same way as the window menu's Snap: it takes that whole side and the other windows
    -- share the rest (alone on its desktop it floats into the half)
    local p = SNAP_PARTS[name]
    snap_part(addr, p[1], p[2], p[3], p[4], box.x, box.y + (bar or 0), box.w, box.h - (bar or 0))   -- box has the title bar
end

-- Super+T and the window menu's Floating: a window tiled and floated again comes back where you left it
-- (Hyprland keeps its floating size but centres it). Another window than the focused one just toggles.
function float_toggle(addr)
    local a = hl.get_active_window()
    if a and addr and a.address ~= addr then a = nil end
    if not a then
        if addr then hl.dispatch(hl.dsp.window.float({ action = "toggle", window = "address:" .. addr })) end
        return
    end
    local win, was = "address:" .. a.address, a.floating   -- `a` is live: read it before the toggle
    if was and (a.fullscreen or 0) == 0 then float_spot[a.address] = { x = a.at.x, y = a.at.y } end
    hl.dispatch(hl.dsp.window.float({ action = "toggle", window = win }))
    local s = not was and float_spot[a.address]
    local m = s and hl.get_monitor_at({ x = s.x, y = s.y })
    if m then   -- only onto a screen that is still there
        local W, H = screen_size(m)
        if s.x >= m.x and s.x < m.x + W and s.y >= m.y and s.y < m.y + H then
            hl.dispatch(hl.dsp.window.move({ x = s.x, y = s.y, window = win }))
        end
    end
end

-- The window menu's Snap (Quickshell WindowMenu.qml): part {fx, fy, fw, fh} of the screen. A part that is a whole
-- side (a full-height column or full-width row at an edge) tiles: the window takes that side of the dwindle layout
-- and the other tiled windows share the rest, at the part's size. Quarters, the middle column, a window alone on its
-- desktop and other layouts float into the box (x, y, w, h) the menu worked out, as there is no tiled shape for them.
function snap_part(addr, fx, fy, fw, fh, x, y, w, h)
    local function find(ad) for _, v in ipairs(hl.get_windows()) do if v.address == (ad or addr) then return v end end end
    local a = find()
    if not a or not a.workspace then return end
    local win = "address:" .. addr
    if (a.fullscreen or 0) > 0 then
        hl.dispatch(hl.dsp.window.fullscreen({ action = "toggle", mode = a.fullscreen == 1 and "maximized" or "fullscreen", window = win }))
    end
    local cols = fh > 0.999 and (fx < 0.001 or fx + fw > 0.999)
    local rows = fw > 0.999 and (fy < 0.001 or fy + fh > 0.999)
    local others = {}
    for _, v in ipairs(hl.get_windows()) do
        if v.address ~= addr and not v.floating and v.workspace and v.workspace.id == a.workspace.id then others[#others + 1] = v end
    end
    if not (cols or rows) or #others == 0 or a.workspace.tiled_layout ~= "dwindle" then
        hl.dispatch(hl.dsp.window.float({ action = "enable", window = win }))
        hl.dispatch(hl.dsp.window.resize({ x = w, y = h, window = win }))
        hl.dispatch(hl.dsp.window.move({ x = x, y = y, window = win }))
        return
    end
    if a.floating then
        float_spot[addr] = { x = a.at.x, y = a.at.y }   -- Maximise / Floating float it back here
        hl.dispatch(hl.dsp.window.float({ action = "disable", window = win }))
    end
    hl.dispatch(hl.dsp.focus({ window = win }))   -- layout messages act on the focused window
    hl.dispatch(hl.dsp.layout("movetoroot"))      -- one side of the screen is this window, the other the rest
    -- geometry is live: read it after each step. k = the axis the part splits (x for columns, y for rows)
    local k = cols and "x" or "y"
    local function span(list)   -- where the windows sit along k: from, to
        local lo, hi = math.huge, -math.huge
        for _, v in ipairs(list) do lo = math.min(lo, v.at[k]); hi = math.max(hi, v.at[k] + v.size[k]) end
        return lo, hi
    end
    local function fresh() local l = {} for _, v in ipairs(others) do l[#l + 1] = find(v.address) or v end return l end
    a, others = find(), fresh()
    local olo = span(others)
    if math.abs(olo - a.at[k]) < 2 then   -- the rest sits beside it along the other axis: split the other way
        hl.dispatch(hl.dsp.layout("togglesplit"))
        a, others = find(), fresh()
    end
    local first = fx < 0.001 and fy < 0.001   -- the part is the left column or the top row
    olo = span(others)
    if (a.at[k] < olo) ~= first then hl.dispatch(hl.dsp.layout("swapsplit")); a, others = find(), fresh() end
    -- its share of the room both sides take, the gap between them left out (half and half = the layout's own split)
    local lo, hi = span(others)
    local room = a.size[k] + (hi - lo)
    local size = math.floor((cols and fw or fh) * room + 0.5)
    hl.dispatch(hl.dsp.window.resize({ x = cols and size or a.size.x, y = cols and a.size.y or size, window = win }))
end

-- Chrome's tab drag closes a floating window and opens a new one where the tab is dropped (the minimize plugin
-- calls this for it): floating again at its old size under the pointer, or snapped if dropped on an edge
function tab_drop(addr, w, h, x, y)
    local win = "address:" .. addr
    hl.dispatch(hl.dsp.window.float({ action = "enable", window = win }))
    hl.dispatch(hl.dsp.window.resize({ x = w, y = h, window = win }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(x - w / 2), y = math.floor(y - 16), window = win }))
    edge_snap(addr, x, y, 0)
end

function apply_windows()
    local w = WINDOWS
    hl.config({
        general    = { layout = w.layout, resize_on_border = w.resizeOnBorder, snap = { enabled = w.snap, window_gap = w.snapDistance, monitor_gap = w.snapDistance } },
        dwindle    = { force_split = w.newSplit, smart_split = w.smartSplit },
        master     = { new_status = w.masterNew, orientation = w.masterSide, mfact = w.masterSize },
        scrolling  = { column_width = w.columnWidth },
        input      = { follow_mouse = w.followMouse and 1 or 0 },
        cursor     = { no_warps = not w.warpCursor, hide_on_key_press = w.hideCursorTyping, inactive_timeout = w.pointerIdle },
        binds      = { workspace_back_and_forth = w.backAndForth },
        decoration = { inactive_opacity = w.inactiveOpacity, dim_inactive = w.dimInactive, dim_strength = w.dimStrength },
        misc       = { focus_on_activate = w.focusOnActivate, on_focus_under_fullscreen = w.underFullscreen },
        layout     = { single_window_aspect_ratio = w.alone == "narrow" and { 4, 3 } or { 0, 0 } },
    })
    -- a window with its workspace to itself (also maximised: f[1]): no gaps, frame or corners
    if w.alone == "edge" and #alone_rules == 0 then
        for _, ws in ipairs({ "w[tv1]", "f[1]" }) do
            alone_rules[#alone_rules + 1] = hl.workspace_rule({ workspace = ws, gaps_in = 0, gaps_out = 0 })
            alone_rules[#alone_rules + 1] = hl.window_rule({ name = "settings-alone-" .. ws, match = { float = false, workspace = ws }, border_size = 0, rounding = 0 })
        end
    end
    for _, r in ipairs(alone_rules) do r:set_enabled(w.alone == "edge") end
    if setup_plugins then setup_plugins() end   -- title bars on or off (plugins.lua, loaded after this)

    for _, r in ipairs(app_rules) do r:set_enabled(false) end
    app_rules = {}
    -- every new window floating (the Control Center's Floating tile); the per-app rules below still apply
    if w.floatAll then app_rules[1] = hl.window_rule({ name = "settings-float-all", match = { class = ".*" }, float = true }) end
    -- apps: { class = regex, open = "normal"|"float"|"pin" (floating, on top)|"maximize"|"fullscreen", workspace = 0 (any)..10 }
    for key, a in pairs(w.apps or {}) do
        if type(a) == "table" and type(a.class) == "string" and a.class ~= "" then
            local rule = { name = "settings-app-" .. key .. "-" .. a.class, match = { class = a.class } }
            if a.open == "float" then rule.float = true; rule.center = true
            elseif a.open == "maximize" then rule.maximize = true
            elseif a.open == "fullscreen" then rule.fullscreen = true end
            if a.pin or a.open == "pin" then rule.float = true; rule.center = true; rule.pin = true end
            if (tonumber(a.workspace) or 0) > 0 then rule.workspace = tostring(math.floor(a.workspace)) end
            app_rules[#app_rules + 1] = hl.window_rule(rule)
        end
    end
end

apply_windows()
