# shellcheck shell=bash
# One look, no switching (2026-12-10): the `theme` command and the theme template left the repo. Their links in
# ~/.local/bin and ~/.local/share/hyprism/themes/_template now point at nothing; the broken ones are removed.
f=$HOME/.local/bin/theme
[[ -L $f && ! -e $f ]] && run rm -f "$f"
d=$HOME/.local/share/hyprism/themes/_template
while IFS= read -r -d '' f; do
    [[ -L $f && ! -e $f ]] && run rm -f "$f"
done < <(find "$d" -depth -print0 2>/dev/null)
[[ -d $d ]] && run find "$d" -depth -type d -empty -delete
true
