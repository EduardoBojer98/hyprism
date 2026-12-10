# shellcheck shell=bash
# Poster and Monolith left the desktop (2026-12-10): Lumen is the one theme, in the island's black and emerald.
# Their links in ~/.local/share/hyprism/themes/ and their drawn wallpapers in ~/.cache/hyprism/wallpapers/ now
# point at nothing. Broken links and the emptied folders are removed, and the cached pictures. A saved "poster" or
# "monolith" moves to Lumen by itself (Config.qml renamedThemes).
d=$HOME/.local/share/hyprism/themes
for t in poster monolith; do
    while IFS= read -r -d '' f; do
        [[ -L $f && ! -e $f ]] && run rm -f "$f"
    done < <(find "$d/$t" -depth -print0 2>/dev/null)
    [[ -d $d/$t ]] && run find "$d/$t" -depth -type d -empty -delete
    for f in "${XDG_CACHE_HOME:-$HOME/.cache}"/hyprism/wallpapers/"$t"-*.png; do
        [[ -f $f ]] && run rm -f "$f"
    done
done
true
