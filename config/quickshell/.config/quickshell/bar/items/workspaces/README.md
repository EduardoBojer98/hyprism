# Bar item: workspaces

This screen's workspaces: a quiet capsule for each one with apps, holding its number and small icons of those apps.
The current one's capsule is tinted with the accent, with an accent number, and the tint springs from one to the next; it
turns grey while you work on another screen. Empty ones are a faint number, one that needs attention has an amber capsule.
Hovering a cell lists its windows. Click goes to one, scroll steps through them. The + after them
(Settings > Workspaces > New workspace button) opens a new one.

## Its settings (`bar.items.workspaces` in `settings.json`, or Menu Bar > Item settings)

| Setting | Default | What it does |
|---|---|---|
| `numbers` | `true` | The workspace number in each cell (off: a dot, or just the icons) |
| `icons` | `true` | Up to three app icons per workspace, then "+n" |
| `empty` | `true` | Show workspaces with no windows (off: only the current one and those with windows) |

Shared settings (enabled): [docs/bar.md](../../../../../../../docs/bar.md).
