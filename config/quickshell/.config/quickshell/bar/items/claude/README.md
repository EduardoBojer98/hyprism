# Bar item: claude

What your coding agents are doing, as Clawd, Claude Code's pixel mascot. It hops and shows a red number while sessions
wait for you, types while one works, cheers with a green check when one has finished and sleeps when all are idle. After
five minutes of waiting it turns red and stops being polite (not during Do Not Disturb).

It knows Claude Code (in the Claude app and in terminals), Claude Code on a local model (its own folder `~/.claude-local`),
Codex, and the models Ollama holds in memory. Hidden while none of them runs, in the background neither.

Click opens the panel:

- a card for each session that needs you, with a button that takes you there. With "Allow or deny in the panel" on, a
  permission request shows in full what will run, with Deny, Allow for session (the rule it adds stands above) and Allow once
- the sessions working or finished: what they do or said last, project, since when, and how full their context is (until
  Claude Code sums the conversation up)
- the idle ones, and New session in one of the folders you worked in last (needs the Claude app)
- how much of your plan is used, and Codex's limits while it runs

Click a session to go to it, Clawd for a somersault. `Super+Alt+A` goes to the session that has waited longest, or opens the
panel when none waits.

It reads the files the agents keep themselves (the script `agent-sessions`) and Claude Code's own `/usage`, which asks no
model. Those files are not a documented interface: an update may change them, and the item then shows less or hides. Codex
doesn't write down that it waits for you, so a request to leave its sandbox shows as "May be waiting".

Its own settings:

| Setting | Default | What it does |
|---|---|---|
| `sound` | `false` | One sound when a session has waited five minutes; never during Do Not Disturb |

"Allow or deny in the panel" is a switch in the item's settings. It isn't kept here: it adds a `PermissionRequest` hook to
`~/.claude/settings.json` (the file before is kept as `settings.json.before-hyprism`) or takes it out. The same from a terminal:
`agent-sessions hook on`, `agent-sessions hook off`.

Shared settings (click, rightClick, scroll, tooltip, enabled): [docs/bar.md](../../../../../../../docs/bar.md).
