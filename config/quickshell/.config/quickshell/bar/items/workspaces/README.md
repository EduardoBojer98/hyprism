# Bar item: workspaces

This screen's workspaces in one pill: a cell per workspace with its number and small icons of the apps open on it.
The current one is an accent pill that springs from cell to cell; empty ones are faint, one that needs attention
is amber. Hovering a cell lists its windows. Click goes to one, scroll steps through them. The + after them
(Settings > Workspaces > New workspace button) opens a new one.

## Its settings (`bar.items.workspaces` in `settings.json`, or Menu Bar > Item settings)

| Setting | Default | What it does |
|---|---|---|
| `numbers` | `true` | The workspace number in each cell (off: a dot, or just the icons) |
| `icons` | `true` | Up to three app icons per workspace, then "+n" |
| `empty` | `true` | Show workspaces with no windows (off: only the current one and those with windows) |

Shared settings (enabled): [docs/bar.md](../../../../../../../docs/bar.md).
