# shellcheck shell=bash
# Login screen: greetd runs ReGreet inside cage, on one screen: the laptop panel when its lid is open, else the
# last one plugged in (cage alone picks the last one, often the external monitor even with the lid open).
# ReGreet gets the active theme's GTK colours (hyprism.css) and the theme's icons and font; PAM unlocks KDE
# Wallet with the login password. The old display manager is disabled, greetd enabled; both take effect at the
# next boot (switching now would end this session).
for c in greetd regreet cage wlr-randr; do
    command -v "$c" >/dev/null || $DRY || {
        warn "$c isn't installed: login screen left as it is. ./install.sh --only packages installs it (Fedora has no ReGreet)."
        exit 0
    }
done

# cage starts with a US keyboard unless told: the login password has to be typeable, with the layouts from Settings > Keyboard
IFS='|' read -r layout variant options <<<"$(login_keyboard)"
xkb=""
if [[ -n $layout && ($layout != us || -n $variant) ]]; then
    xkb="env XKB_DEFAULT_LAYOUT=$layout ${variant:+XKB_DEFAULT_VARIANT=$variant }${options:+XKB_DEFAULT_OPTIONS=$options }"
fi

sys_write /etc/greetd/config.toml "[terminal]
vt = 1

[default_session]
command = \"${xkb}cage -s -m extend -- sh /etc/greetd/session.sh\"
user = \"greeter\""

# runs inside cage before ReGreet: every screen but one goes dark, so the login box isn't stretched over all of them
# shellcheck disable=SC2016 # a script for later, its $ are its own
sys_write /etc/greetd/session.sh '# Written by Hyprism (modules/greeter): ReGreet on one screen, see config.toml
outs=$(wlr-randr | awk '"'"'/^[^ ]/ { print $1 }'"'"')
keep=$(printf "%s\n" $outs | tail -n 1)
internal=$(printf "%s\n" $outs | grep -m 1 -E "^(eDP|LVDS|DSI)-")
grep -qs closed /proc/acpi/button/lid/*/state || keep=${internal:-$keep}
for o in $outs; do [ "$o" = "$keep" ] || wlr-randr --output "$o" --off; done
exec regreet'

# gsettings may be missing on a fresh system: fall back to the defaults below
icons=$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'" || true)
font=$(gsettings get org.gnome.desktop.interface font-name 2>/dev/null | tr -d "'" || true)
sys_write /etc/greetd/regreet.toml "[GTK]
application_prefer_dark_theme = true
theme_name = \"adw-gtk3-dark\"
icon_theme_name = \"${icons:-Papirus-Dark}\"
font_name = \"${font:-Inter 11}\"

[commands]
reboot = [\"systemctl\", \"reboot\"]
poweroff = [\"systemctl\", \"poweroff\"]"

css=$HOME/.config/gtk-4.0/hyprism.css # ThemeSync's colours; a snapshot: the greeter can't read your home
[[ -r $css ]] && sys_write /etc/greetd/regreet.css "$(cat "$css")"

# KDE Wallet opens with the login password, as it did under the old login screen ("-": skipped if missing)
pam=/etc/pam.d/greetd
if [[ -r $pam ]] && ! grep -q pam_kwallet5 "$pam"; then
    sys_write "$pam" "$(cat "$pam")
-auth       optional    pam_kwallet5.so
-session    optional    pam_kwallet5.so auto_start"
fi

old=$(basename "$(readlink /etc/systemd/system/display-manager.service 2>/dev/null)")
if [[ $old != greetd.service ]] && _sys_unit_exists greetd.service; then # no systemd (container): nothing to switch
    # one login manager at a time, so the old one goes first; if greetd won't enable, the old one comes back.
    # Both are on record, so ./install.sh uninstall switches back (greetd off, the old one on, at next boot).
    [[ -n $old ]] && sys_disable "$old"
    sys_enable_boot greetd.service || {
        [[ -n $old ]] && run sudo systemctl enable "$old"
        exit 1
    }
fi
