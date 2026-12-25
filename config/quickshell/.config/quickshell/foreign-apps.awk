# Prints the ids of the apps made for another desktop: .desktop files whose OnlyShowIn names none of the desktops in
# `here` ("Hyprland", or a:b as in XDG_CURRENT_DESKTOP). Search.qml ranks them lower. The files come in XDG order, so
# your own copy of an entry wins over the system's. Tested by tests/foreign-apps.sh.
BEGIN { FS = "="; n = split(here, names, ":"); for (i = 1; i <= n; i++) mine[names[i]] = 1 }
FNR == 1 {
    id = FILENAME
    sub(/^.*\/applications\//, "", id); gsub(/\//, "-", id); sub(/\.desktop$/, "", id)
    skip = id in seen; seen[id] = 1; main = 0
}
skip { next }
/^\[/ { main = $0 ~ /^\[Desktop Entry\]/; next }
main && $1 ~ /^OnlyShowIn *$/ {
    n = split($2, only, ";"); ok = 0
    for (i = 1; i <= n; i++) { gsub(/[ \r]/, "", only[i]); if (only[i] in mine) ok = 1 }
    if (!ok) print id
}
