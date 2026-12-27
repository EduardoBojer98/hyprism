# Modular Control Center: plan

Status: built on 2026-12-27. The owner picked four of the six layouts in `index.html`: Orbs (the standard one), Tiles, Rows
and Shelf. Bento and Rail were not built. What differs from the plan below: the conversion is settings format 10 in
`Config.qml` (`ControlCenterConvert.js`), not a migration script, and where Shelf has no room for its list beside the
blocks, the list lies over the half its block isn't in.

## What phones do, and what we take

- iOS 18 and later: a grid of 4 columns, blocks resized by a corner handle, a gallery to add from, "-" to remove.
- Android 16: small (icon) or wide (icon and label) tiles; the icon switches, the label opens the list; Undo after a
  change, Reset at the end; the gallery is grouped by kind.
- We take all of these. We leave out pages: the panel scrolls, and a desktop has room.

## Today

Fixed sections (large tiles, sliders, round buttons, media, power). A tile moves within its group and is large or
small. Sliders, media and power can't share a row with tiles. The panel's order is spread over six settings lists.

## The model

One list replaces the sections: `controlCenter.blocks: ["wifi:2x1", "vol:1x2", ...]`, in reading order. Each block goes
to the first gap it fits, so there are no coordinates to repair on another width. `controlCenter.layout` names the
layout. Each layout keeps its own list (`blocks` is keyed by layout), so trying another one loses nothing.

A block registry in `ControlCenter.qml` (it grows out of today's `items`) says for each: name, glyph, status, kind
(toggle, slider, media, power, action), the sizes it comes in and the list it opens. Your own actions and the
foot's shortcuts become blocks as well.

## Steps

1. **Grid.** `WidgetGrid.js` already packs, cleans and moves widgets. Give it a column count and `WxH` sizes; extend
   `tests/widget-grid.sh`. Widgets keep working unchanged.
2. **Settings and migration.** Add `layout` and `blocks` (`ConfigData.qml`, `Config.qml`, settings reference, coverage
   test). A new migration turns `sections`, `tiles`, `toggles`, `sliders`, `hidden` and `shortcuts` into `blocks`, with
   a backup of `settings.json`. A test runs it on saved samples.
3. **Blocks.** `ControlCenterGrid.qml` places them; one `CcBlock` per kind draws itself from its size. Lists
   (`ControlCenterDrops`, `ControlCenterSliders`) keep their content and services; only their frame changes.
4. **Layouts.** Each is a small description (columns, row height, gaps, corner shape, how a list opens) and not a copy
   of the panel. Colours stay with the theme.
5. **Editing in place.** The pencil in the panel's head: drag, corner handle, remove, add, Undo, Done. Arrow keys
   move, `+` and `-` resize, Delete removes. Built on `DragItem` and `DropSpot`.
6. **Settings page.** Layout picker, the live panel as the editor, sizes of the picked block, a searchable gallery,
   Undo and Reset.
7. **Clean up.** Remove the old section parts and the unused `bento` and `hud` branches (no shipped theme uses
   them). `Flyouts.qml` and `Flyout.qml` use the lists, so they are checked too.
8. **Prove it.** `tests/lint.sh`, the grid and migration tests, and `tests/nested.sh` screenshots of every layout in
   light and dark, with a list open and while editing. Changelog, user guide and screenshots in the same commits.

## Risks

- A saved arrangement must survive: the migration is tested before anything old is removed.
- The panel is embedded in the island, which sizes itself to it. Shelf is wider than the island's panels today, so it
  needs its own width there and a narrow form on small screens.
- Every layout is one more thing to test at each change. Fewer layouts, less upkeep.
