# Roadmap

What is left. Done work is in `CHANGELOG.md`, the reasons in `DECISIONS.md`.

## Next

- Release 2.1.0.
- Translations: most of the text is English only, and sentences with a value in them can't be translated yet.
- Memory: the shell takes about 360 MB on a test desktop and 650 to 800 MB with three screens and widgets on each.
- Split `SettingsApp.qml` and `Island.qml`, the two largest files.

## Open

- Untested on real use: resizing blocks by dragging in the Tiles, Rows and Shelf layouts, the media controls with a real player,
  unplugging a screen, matching monitors by description.
- The bar's per-screen settings (`bar.monitors`) are still kept by port name.
- Test desktops don't load `~/.config/hypr/settings/*.lua`, so shortcuts and settings written there can't be tested there.
- `qs ipc call config set` drops the outer brackets of a list: start the value with a space (`' [ … ]'`).
- Wide fonts of your own: check the calendar header, weather and Control Center labels for squeezed text.
