-- Environment for apps started inside Hyprland only (KDE never sees these).

-- Hybrid graphics: draw on the built-in card only, so the second card can power off. The link comes from
-- modules/nvidia-hybrid (steps/10-igpu-link.sh); without it Hyprland picks a card itself instead of failing.
-- io.open, not os.execute: os.execute always fails inside Hyprland ("No child processes").
for _, link in ipairs({ "/dev/dri/igpu", "/dev/dri/amd-igpu" }) do -- the second is the name before 2.0
    local gpu = io.open(link, "r")
    if gpu then
        gpu:close()
        hl.env("AQ_DRM_DEVICES", link)
        break
    end
end

-- Hyprism's commands (screenshot, record, theme-wallpaper, ...) live in ~/.local/bin. A login manager starts
-- Hyprland without your shell's PATH (greetd/regreet, SDDM), so binds and the shell would not find them.
-- Before /usr/bin, so a start script there (modules/claude-desktop) wins over the app's own command.
local home, path = os.getenv("HOME") or "", os.getenv("PATH") or "/usr/local/bin:/usr/bin"
local own = (":" .. path .. ":"):find(":" .. home .. "/.local/bin:", 1, true)
if home ~= "" and (not own or own > ((":" .. path .. ":"):find(":/usr/bin:", 1, true) or own)) then
    hl.env("PATH", home .. "/.local/bin:" .. path)
end

-- The shell's allocator (jemalloc), about 70 MB less on a test desktop: no huge pages (they round its memory up),
-- 4 pools instead of 4 per core, and freed memory goes back to the system after 1 s, not 10.
-- Set here, not where qs starts, so every way of starting it gets it; programs without jemalloc ignore it.
hl.env("MALLOC_CONF", "thp:never,narenas:4,dirty_decay_ms:1000")

hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto") -- VS Code, Chrome and other Electron apps run natively on Wayland
-- Qt apps: qt6ct where installed (ThemeSync writes its colour scheme, so they follow the theme); else KDE's
-- platform theme where Plasma's integration is installed; else Qt's own GTK3 theme (follows ThemeSync's GTK light/dark)
local function has_plugin(name)
    for _, d in ipairs({ "/usr/lib/qt6/plugins", "/usr/lib64/qt6/plugins" }) do
        local f = io.open(d .. "/platformthemes/" .. name, "r")
        if f then f:close(); return true end
    end
    return false
end
local qt6ct = has_plugin("libqt6ct.so")
hl.env("QT_QPA_PLATFORMTHEME", qt6ct and "qt6ct" or has_plugin("KDEPlasmaPlatformTheme6.so") and "kde" or "gtk3")
-- KDE apps (Dolphin) load a KDE colour scheme over qt6ct's palette: a kdeglobals early on the config path picks
-- ThemeSync's Hyprism scheme. Only here: your ~/.config/kdeglobals and Plasma are left alone.
if qt6ct then
    local mine, dirs = os.getenv("HOME") .. "/.config/hyprism/kde", os.getenv("XDG_CONFIG_DIRS")
    dirs = (dirs and dirs ~= "") and dirs or "/etc/xdg"
    if not dirs:find(mine, 1, true) then hl.env("XDG_CONFIG_DIRS", mine .. ":" .. dirs) end -- a reload keeps one copy
end
-- Cursor: Settings > Appearance > Cursor saves it in settings/theme.lua (folder name, not the title)
local tok, theme = pcall(require, "settings.theme")
theme = tok and type(theme) == "table" and theme or {}
local cursor = theme.cursor ~= nil and theme.cursor ~= "" and theme.cursor or "default"  -- the system's cursor (/usr/share/icons/default)
local size = tostring(theme.cursor_size or 24)
hl.env("XCURSOR_THEME", cursor)
hl.env("XCURSOR_SIZE", size)
hl.env("HYPRCURSOR_THEME", cursor)
hl.env("HYPRCURSOR_SIZE", size)

-- Language & Region (Settings app writes settings/language.lua): LANG, LANGUAGE and LC_* for apps
-- started in this session. KDE keeps its own language.
local ok, lang = pcall(require, "settings.language")
if ok and type(lang) == "table" then for k, v in pairs(lang) do hl.env(k, v) end end
