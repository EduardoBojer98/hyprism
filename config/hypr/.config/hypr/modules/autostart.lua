-- Started with Hyprland only. These are not systemd services on purpose:
-- graphical-session.target is also reached in KDE, and these must not run there.
-- Hyprland's log, so a crash or a freeze after sleep leaves evidence (hypr-crashlog keeps a copy on disk)
hl.config({ debug = { disable_logs = false } })

hl.on("hyprland.start", function()
    -- A test session (tests/nested.sh) is a window inside your real desktop: it gets the shell and a
    -- wallpaper only. No idle timer, mounts or services, which would act on the real session.
    if os.getenv("HYPRISM_TEST") then
        hl.exec_cmd("qs")
        hl.exec_cmd("hyprpaper")
        return
    end
    -- password prompts for apps: its user unit, else the binary (Arch: /usr/lib, Fedora: /usr/libexec)
    hl.exec_cmd("systemctl --user start hyprpolkitagent || if [ -x /usr/lib/hyprpolkitagent/hyprpolkitagent ]; then /usr/lib/hyprpolkitagent/hyprpolkitagent;"
        .. " elif [ -x /usr/libexec/hyprpolkitagent ]; then /usr/libexec/hyprpolkitagent; fi")
    hl.exec_cmd("hypr-plugins")                            -- repo plugins (title-bar minimise), ~/.local/bin/hypr-plugins
    -- Quickshell: bar, dock, OSD, notifications. Started again 3 s after it exits (a crash, `shell-stop`); -n skips
    -- a start while another instance runs, so a restart by hand (desktop-reset, `qs &`) never makes two.
    -- No crash window: after a crash while it quits, that kept the bar away until you closed it (coredumpctl has the crash)
    hl.exec_cmd("while :; do QS_DISABLE_CRASH_HANDLER=1 qs -n; sleep 3; done")
    hl.exec_cmd("hyprpaper")                                -- wallpaper
    -- GTK look (light or dark, accent, icons, fonts): Quickshell's ThemeSync sets it from the theme once
    -- Settings have loaded. dconf is shared with KDE, and KDE re-applies Breeze at its own login.
    hl.exec_cmd("hypr-crashlog keep")                       -- Hyprland log on disk + sleep/wake marks; `hypr-crashlog` reports
    hl.exec_cmd("hypridle -c ~/.config/hypr/settings/hypridle.conf") -- lock / screen off / sleep (Settings > Lock & Sleep)
    hl.exec_cmd("command -v udiskie >/dev/null && udiskie --automount --notify --no-tray")  -- USB drives mount when plugged in
    -- clipboard history (Super+V), ~/.local/bin/clipstore: the last copy back on the clipboard, then every new one is kept
    hl.exec_cmd("clipstore restore; exec wl-paste --watch clipstore store")
    hl.exec_cmd("[ -f ~/.config/monswitch.conf ] && monswitch sync")                           -- align Hyprland to the actual monitor input on start/resume
    hl.exec_cmd("[ -f ~/.config/monswitch.conf ] && monswitch watch")                          -- follows input switches made on the monitor itself
    -- Give user services this session's display and Hyprland socket
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE __EGL_VENDOR_LIBRARY_FILENAMES"
        .. " GDK_DISABLE XDG_CURRENT_DESKTOP XDG_SESSION_TYPE")
    -- Secret Service (browsers, Git, apps): unlock KWallet with the login password when it is installed,
    -- else start GNOME Keyring's secrets store. Neither needs a desktop environment around it.
    -- After the line above: run at the very start, ksecretd never joined the bus (2026-10-31 audit).
    hl.exec_cmd("sleep 1 && if [ -x /usr/lib/pam_kwallet_init ]; then /usr/lib/pam_kwallet_init; elif [ -x /usr/libexec/pam_kwallet_init ]; then /usr/libexec/pam_kwallet_init;"
        .. " elif command -v gnome-keyring-daemon >/dev/null; then gnome-keyring-daemon --start --components=secrets; fi")
    hl.exec_cmd("sleep 3 && startup-apps")                  -- ~/.config/autostart, Settings > Startup Apps
    hl.exec_cmd("sleep 5 && hardware-check")               -- a notice when the hardware changed (~/.local/bin/hardware-check)
end)
