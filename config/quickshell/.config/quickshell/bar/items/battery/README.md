# Bar item: battery

The battery level and the charger:

| It shows | It means |
|---|---|
| plain frame | on battery; red with a `!` when low |
| green frame and fill, a bolt | charging |
| green frame, a plug | connected, but full or at the charge limit |

Words show `+` while charging and `=` while connected without charging. Hidden on a machine without a battery. Turns red when low (its own
rule, so no `warn` / `critical`). Click opens its flyout: charge, what it is doing, the draw and the time left (only on battery), CPU
temperature, fans, the power mode and Caffeine. Where the percentage shows is set in Settings → Menu Bar.

Its own settings: none. Shared settings (click, rightClick, scroll, tooltip, enabled): [docs/bar.md](../../../../../../../docs/bar.md).
