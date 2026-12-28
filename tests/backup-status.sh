#!/usr/bin/env bash
# backup-status: no program, never backed up, Pika's history (only the runs that worked), restic's cache.
set -euo pipefail
cd "$(dirname "$0")/.."
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/h/.config/pika-backup" "$t/h/.cache/restic/abc/snapshots/1f"
ln -s "$(command -v python3)" "$t/bin/python3"
ask() { HOME=$t/h XDG_CONFIG_HOME='' XDG_CACHE_HOME='' PATH=$t/bin python3 config/scripts/.local/bin/backup-status; }
is() { [[ $(ask) == "$2" ]] || {
    echo "xx $1: $(ask), expected $2"; exit 1
}; }
[[ -d /var/lib/flatpak/app/org.gnome.World.PikaBackup || -d /var/lib/flatpak/app/org.gnome.DejaDup ]] || is "none installed" '{"tool": "", "last": 0}'
printf '#!/bin/sh\n' | tee "$t/bin/pika-backup" >"$t/bin/restic"
chmod +x "$t/bin/pika-backup"
is "never" '{"tool": "Pika Backup", "last": 0}'
cat >"$t/h/.config/pika-backup/history.json" <<'J'
{"b1": {"run": [{"end": "2026-12-03T10:00:00.123456+01:00", "outcome": {"Failed": "x"}}, {"end": "2026-12-02T10:00:00.123456+01:00", "outcome": {"Completed": {"stats": {}}}}],
 "last_completed": {"end": "2026-12-02T10:00:00+01:00", "outcome": {"Completed": {"stats": {}}}}}}
J
is "the last that worked" "{\"tool\": \"Pika Backup\", \"last\": $(date -d 2026-12-02T10:00:00+01:00 +%s)}"
chmod +x "$t/bin/restic"
touch -d 2026-12-05T00:00:00Z "$t/h/.cache/restic/abc/snapshots/1f/x"
touch -d 2026-12-04T00:00:00Z "$t/h/.cache/restic/abc/snapshots/1f"
is "the newest of two programs" "{\"tool\": \"restic\", \"last\": $(date -d 2026-12-05T00:00:00Z +%s)}"
echo "ok: backup status"
