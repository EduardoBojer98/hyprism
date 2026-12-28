-- Window rules (Hyprland 0.53+ syntax: a name, a match table, then effects).

hl.window_rule({
    name  = "suppress-maximize-events", -- apps can't maximize themselves; the minimize plugin hands their request to maximise_button()
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({
    name  = "float-small-tools",
    match = { class = "^(org.pulseaudio.pavucontrol|blueman-manager|nm-connection-editor)$" },
    float = true,
})

-- Frosted glass behind the Quickshell bar, dock, OSD and notifications
hl.layer_rule({
    name  = "blur-shell",
    match = { namespace = "^qs-.*$" },  -- rules must match the whole name
    blur         = true,
    blur_popups  = true,   -- Control Center and menus are popups of the bar
    ignore_alpha = 0.5,   -- blur behind glass surfaces only, never behind a panel's see-through dim of the desktop
    no_anim      = true,  -- the shell animates its own layers (Settings > Appearance > Motion); a Hyprland fade on top doubled it
})

-- the "Frosted" look of the see-through bar (Bar.qml) and the dock (Dock.qml): their overlay sits on a
-- layer of its own and is blurred at any strength, down to a trace at 0%
hl.layer_rule({
    name  = "blur-frosted-backdrop",
    match = { namespace = "^qs-(bar|dock)blur$" },
    ignore_alpha = 0,
})

-- The layers that are always there cover much of the screen, and Hyprland blurs all of a layer's area again whenever anything
-- under it changes, seen or not: up to six times the graphics work for a moving window. So they are blurred only while
-- there is something to see through. The island is never (97% solid); the dock and widgets are in light mode.
-- Called again by apply_theme (look.lua).
function apply_layer_blur()
    hl.layer_rule({ name = "blur-island", match = { namespace = "^qs-(island|hotcorner)$" }, blur = false })
    hl.layer_rule({ name = "blur-dock-widgets", match = { namespace = "^qs-(dock|widgets)$" }, blur = THEME.see_through })
    hl.layer_rule({ name = "blur-dock-frosted", match = { namespace = "^qs-dockblur$" }, blur = THEME.dock_frosted })
end
apply_layer_blur()

-- the screenshot picker (ScreenPicker.qml; slurp's "selection" without the shell): no fade-out, so the dimmed veil and the accent
-- selection are gone the moment grim captures (a fading layer showed up tinted in the screenshot)
hl.layer_rule({
    name    = "screenshot-picker",
    match   = { namespace = "^(selection|hyprism-picker)$" },
    no_anim = true,
})

-- Satty, the screenshot editor (~/.local/bin/screenshot): floating, centred, sized to the screen
-- it opens on (its own --resize ignores the laptop's 1.2 scale and overflows), opens instantly.
hl.window_rule({
    name   = "screenshot-editor",
    match  = { class = "^com\\.gabm\\.satty$" },
    float  = true,
    size   = "(monitor_w*0.86) (monitor_h*0.86)",
    center = true,
    no_anim = true,
})

-- Drop-down terminal (~/.local/bin/dropterm, Super+`): its own special workspace, wide and short, at the top
hl.window_rule({
    name      = "dropterm",
    match     = { class = "^linuxsetup\\.dropterm$" },
    workspace = "special:drop",
    float     = true,
    size      = "(monitor_w*0.72) (monitor_h*0.48)",
    move      = "(monitor_w*0.14) (monitor_h*0.06)",
})

hl.window_rule({
    name  = "float-picture-in-picture",
    match = { title = "^Picture-in-Picture$" },
    float = true,
})

-- File pickers (Settings > Wallpaper > Browse…, any app's Open/Save through the GTK portal; zenity hands its picker
-- to the portal): floating and centred, so they open over the floating Settings window instead of tiling behind it
hl.window_rule({
    name   = "file-pickers",
    match  = { class = "^(zenity|xdg-desktop-portal-gtk)$" },
    float  = true,
    center = true,
})

hl.window_rule({
    name   = "settings-app",
    match  = { class = "^org\\.quickshell$", title = "^Settings$" },
    float  = true,
    size   = "1020 700",
    center = true,
})
