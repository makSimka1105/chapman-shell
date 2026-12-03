# grid-r1 repro scenarios

Base commit b4c88a9, sandbox CHAPMAN_SANDBOX_ID=grid-r1, state copied from
~/.local/state/chapman-shell (live build is an older nix store build
akw6x2zw2gyc11dhkahmrf1h9a6rdydx, pre-EditableGrid; repro runs HEAD code on a copy
of live state). Sandbox HOME has no user modules and no MPRIS player, so
chapman/lid and media render hidden there; in the live build the bundled modules
directory is absent from the store, so chapman/awake, chapman/dnd, chapman/layout
and chapman/power render hidden as well. Hidden tiles are exactly the ones the
old packing still counted.

## (a) widgets shuffle when row count decreases

Fixture shuffle-before.json (live copy minus wifi, rows 5, columns 7).
Action: click the rows pill minus once (notch bottom chrome, screen coords
941,347 at cell width 78). Old result shuffle-after.json: repack(4) sees
keepRows < packing.rows and substitutes compactPacking, a full greedy repack.
notifications (0,3)->(5,2), layout (5,3)->(0,3), dnd (2,3)->(1,3),
awake (0,4)->(4,3), lid (6,3)->(3,3), power (4,3)->(5,3), settings (3,3)->(2,3).
Only the empty edge row should have been removed, or the occupied edge blocked
with a reason; no tile outside the removed row may move.
Frames: shots/grid-r1/repro-05-after-remove.png, repro-06-after-rows-minus.png,
repro-07-rows4-shuffle.png.

## (b) visually empty fifth row cannot be removed

Two faces of one bug: minRows comes from compactPacking, which counts hidden
tiles and applies an area lower bound ceil(area/columns).
Face 1, live copy as-is: rows 5, columns 7, area 29 -> minimum 5, minus disabled
at 5 although in live the fifth row holds only the hidden chapman/awake.
Face 2, fixture empty-edge.json (columns 6, rows 5, media 2x2 at (0,3) hidden in
sandbox): rows 2,3,4 render empty, minus enabled, but clicking it runs the full
repack: wifi (3,0)->(0,2), media (0,3)->(3,0). Expected: rows 5->4->3->2 with
clock and wifi untouched, then 2->1 blocked naming clock.
Frames: repro-08-empty-edge-before.png, repro-09-empty-edge-after.png.

## (c) rows return from 5 to 7 after a settings-grid change

Fixture rows-return.json: rows 5, columns 7, rows 0-4 fully occupied by visible
or hidden-but-enabled tiles, plus clock 3x2 saved at (0,4) overflowing the grid
(positions of this shape were written by pre-HEAD builds and by the legacy
column-array migration, which drops row). IslandConfig.placeItems runs on every
ConfigStore change, including IslandSection slider writes and file load: the
overflowing clock fails the reserved check, firstFit puts it below the whole
grid at (0,5) and rows becomes max(5, 5+2) = 7. Written state, read state and UI
all show 7 afterwards and survive restart; the user's 5 is gone.
Exact trigger: any write to config/island.json (settings Cell width slider,
tile remove, editor commit) fires onChanged -> placeItems; with an overflowing
tile present the row count jumps instead of staying where the user put it.
Frame: repro-10-rows-return-load.png.

## Expected geometry under the new policy

empty-edge.json: rows 5->4->3->2 keep clock (0,0,3x2) and wifi (3,0,2x1);
media stays stored at (0,3) hidden; 2->1 blocked, blocker clock.
columns 6->5 keeps everything (col 5 empty); 5->4 blocked, blocker wifi.
occupied-edge.json: rows 3->2 blocked, blocker battery, nothing moves;
columns 6->5 ok, 5->4 blocked, blocker wifi.
rows-return.json: load and settings writes keep rows 5 and clock stored at
(0,4) hidden; no inflation, no repack.
Sizes and positions survive an edit from the other UI (editor resize then
settings cell width write), closing settings and a sandbox restart.

## (d) additional finding: inside-grid drag starved by the slot MouseArea

GridSlot kept a full-slot MouseArea with acceptedButtons LeftButton at z:1 in
edit mode. It accepted the press before the DragHandler/WidgetDragHandler could
grab, so pressing and dragging a tile inside the notch never started a drag
(the "moving inside the notch works poorly" half of regression 1). The MouseArea
now uses acceptedButtons NoButton with hoverEnabled for the cursor shape, so the
press reaches the drag handlers. Verified by contract phases 6/7: a real press-
move-release gesture moves the wifi tile and commits through the model.

## Sandbox input limitations (documented, not product bugs)

- The sway virtual-pointer seat delivers press+release in one batch; a pill
  MouseArea can miss the press unless the pointer first moves and settles. The
  harness therefore does move/press/release with short sleeps and primes pointer
  focus inside the notch body before touching the chrome pills.
- A catalog drag grabs on the catalog window surface; moving the pointer into
  the notch layer-shell surface cancels the exclusive grab under the virtual
  pointer, so the catalog->notch drop does not commit in the sandbox. Phases 8/9
  capture cursor/ghost/highlight frames and record the (empty) saved cell; the
  commit path itself is unchanged DragManager.drop. With a real pointer the
  exclusive grab persists across surfaces.
- DragManager.globalPoint still assumes a centered catalog window (known
  assumption from 8927ff8). Phase 10 offsets the catalog and captures frames; the
  saved cell is recorded, not asserted.
