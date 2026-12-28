#!/usr/bin/env bash
# calendar-events: adding from a file, repeating events, exceptions, time zones, all-day spans, and that addresses stay private.
set -euo pipefail
cd "$(dirname "$0")/.."
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
export HOME=$t XDG_CONFIG_HOME=$t/c XDG_CACHE_HOME=$t/k TZ=Europe/Berlin
bin=$PWD/config/scripts/.local/bin/calendar-events
python3 - "$bin" <<'PY'
import importlib.machinery, importlib.util, sys
from datetime import date
l = importlib.machinery.SourceFileLoader("ce", sys.argv[1]); sys.dont_write_bytecode = True
ce = importlib.util.module_from_spec(importlib.util.spec_from_loader("ce", l)); l.exec_module(ce)
bad = 0
def eq(what, body, want, a=date(2026, 1, 1), b=date(2026, 12, 31)):
    global bad
    got = [f"{d:%m-%d}" + (" " + h if h else "") for d, h, _ in sorted(ce.expand("BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nUID:1\r\nSUMMARY:x\r\n" + body.replace("\n", "\r\n") + "\r\nEND:VEVENT\r\nEND:VCALENDAR", a, b))]
    if got != want: bad = 1; print("xx " + what + ":", got, "!=", want)
eq("one hour, its zone turned into ours", "DTSTART;TZID=America/New_York:20260310T090000\nDTEND;TZID=America/New_York:20260310T100000", ["03-10 14:00"])
eq("UTC in summer", "DTSTART:20260701T080000Z", ["07-01 10:00"])
eq("a Windows zone name: our time", "DTSTART;TZID=W. Europe Standard Time:20260701T080000", ["07-01 08:00"])
eq("three whole days", "DTSTART;VALUE=DATE:20260501\nDTEND;VALUE=DATE:20260504", ["05-01", "05-02", "05-03"])
eq("over midnight", "DTSTART:20260501T200000\nDTEND:20260502T010000", ["05-01 20:00", "05-02"])
eq("every other week, two days, four times", "DTSTART:20260105T090000\nRRULE:FREQ=WEEKLY;INTERVAL=2;BYDAY=MO,WE;COUNT=4", ["01-05 09:00", "01-07 09:00", "01-19 09:00", "01-21 09:00"])
eq("the same hour after the clocks change", "DTSTART;TZID=Europe/Berlin:20260327T090000\nRRULE:FREQ=DAILY;INTERVAL=2;COUNT=3", ["03-27 09:00", "03-29 09:00", "03-31 09:00"])
eq("without one, until a day", "DTSTART:20260105T090000\nRRULE:FREQ=DAILY;UNTIL=20260108T235959Z\nEXDATE:20260106T090000", ["01-05 09:00", "01-07 09:00", "01-08 09:00"])
eq("the last Friday of a month", "DTSTART;VALUE=DATE:20260130\nRRULE:FREQ=MONTHLY;BYDAY=-1FR;COUNT=3", ["01-30", "02-27", "03-27"])
eq("the 31st skips short months", "DTSTART;VALUE=DATE:20260131\nRRULE:FREQ=MONTHLY;COUNT=3", ["01-31", "03-31", "05-31"])
eq("the last weekday of a month", "DTSTART;VALUE=DATE:20260130\nRRULE:FREQ=MONTHLY;BYDAY=MO,TU,WE,TH,FR;BYSETPOS=-1;COUNT=2", ["01-30", "02-27"])
eq("a birthday from long ago", "DTSTART;VALUE=DATE:19800614\nRRULE:FREQ=YEARLY", ["06-14"])
eq("a day that never comes ends", "DTSTART;VALUE=DATE:20260101\nRRULE:FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=30", [])
eq("one moved, one cancelled", "DTSTART:20260105T090000\nRRULE:FREQ=WEEKLY;COUNT=3\nEND:VEVENT\nBEGIN:VEVENT\nUID:1\nRECURRENCE-ID:20260112T090000\nDTSTART:20260113T110000\nEND:VEVENT\nBEGIN:VEVENT\nUID:1\nRECURRENCE-ID:20260119T090000\nDTSTART:20260119T090000\nSTATUS:CANCELLED", ["01-05 09:00", "01-13 11:00"])
eq("its alarm is no event", "DTSTART;VALUE=DATE:20260501\nBEGIN:VALARM\nDTSTART:20260601T000000\nEND:VALARM", ["05-01"])
eq("nonsense", "DTSTART:tomorrow\nRRULE:FREQ=SOMETIMES", [])
if ce.clean("A\\, b\\nc") != "A, b c": bad = 1; print("xx escaped text")
sys.exit(bad)
PY
day=$(date +%Y%m%d)
printf 'BEGIN:VCALENDAR\r\nX-WR-CALNAME:Work\r\nBEGIN:VEVENT\r\nDTSTART:%sT093000\r\nSUMMARY:Stand-\r\n up\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n' "$day" >"$t/a.ics"
echo "$t/a.ics" | "$bin" add ""
[[ $("$bin" list | jq -r '.[0] | .name + " " + .from') == "Work a file" ]] || {
    echo "xx list: $("$bin" list)"; exit 1
}
[[ $("$bin" events | jq -r --arg d "$(date +%F)" '.days[$d][0] | .time + " " + .title') == "09:30 Stand-up" ]] || {
    echo "xx events: $("$bin" events)"; exit 1
}
[[ $(stat -c %a "$t/c/hyprism/calendars.json") == 600 ]] || {
    echo "xx calendars.json can be read by others"; exit 1
}
rm "$t/a.ics"
"$bin" events | jq -e '(.days | length) == 1 and (.errors | length) == 1' >/dev/null || {
    echo "xx offline: the last copy stays and says so"; exit 1
}
"$bin" remove "$("$bin" list | jq -r '.[0].id')"
[[ $("$bin" list) == "[]" && -z $(ls "$t/k/hyprism/calendars") ]] || {
    echo "xx remove leaves something"; exit 1
}
for wrong in "http://example.org/x.ics" "/etc/hostname" "" "ftp://x"; do
    ! echo "$wrong" | "$bin" add x 2>/dev/null || {
        echo "xx took '$wrong'"; exit 1
    }
done
echo "ok: calendar events"
