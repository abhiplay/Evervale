# Hale Cabin art notes (stored, not wired)

Supplied by the project owner. Stored only; no cabin hub scenes, missions or collision are built (phase P4 is unstarted).
Pixel coordinates are approximate, in image pixels of the 1672x941 originals.

| File | Size | Format |
|---|---|---|
| `res://assets/cabin/hale_cabin_exterior.webp` | 1672x941 | WebP, no alpha (opaque scene) |
| `res://assets/cabin/hale_cabin_interior.webp` | 1672x941 | WebP, no alpha (dark green surround) |

## Exterior (forest clearing)
The carved wooden sign near the front fence reads "Hale Cabin" (about x 540-670, y 655-720).
Possible hotspots: front door (about 885-945, 410-505), porch with rocking chair (about 660-860, 430-580), the two shuttered
windows (about 770-850, 410-460 and 1065-1130, 395-470), chimney (about 1085-1160, 80-185), well (about 250-370, 405-570),
woodshed with logs (about 1310-1480, 280-465), rain barrel (about 985-1030, 540-600), cart wheel (about 1025-1105, 510-590),
chopping block (about 1310-1390, 510-590), washing line (about 320-445, 280-385), log bench (about 470-585, 415-475),
garden crate (about 1200-1255, 480-550), stream with stones on the left edge, dirt path entering at bottom centre (about 760-900, 600-941).
Roof holes and ivy suggest an abandoned, overgrown cabin.

## Interior (top-down / three-quarter room)
Door and entrance step at the bottom centre (about 685-825, 685-925): the natural entry/exit and spawn point.
Possible hotspots: fireplace with mantel lantern and framed picture (about 300-485, 25-365), bookshelf with jars (about 540-690, 170-335),
window over the chest (about 770-900, 140-260) and the chest below it (about 815-890, 275-335), rocking chair (about 225-345, 310-480),
central table with candle, book and mug and two stools (about 660-850, 435-605), large torn rug (about 330-505, 480-645),
bed room at top right (partition wall at about x 990-1010, y 30-385): bed (about 1295-1430, 145-375), nightstand with candle (about 1220-1285, 185-260),
small rug (about 1140-1270, 265-365), window (about 1130-1250, 75-175), kitchen nook at right (about 1095-1480, 415-640): shelf with pots,
hanging herbs, worktable and barrel, coiled rope on the wall (about 1040-1095, 465-550), two front windows (about 415-595 and 915-1095, y 715-850),
barrel bottom left (about 300-370, 800-905), crates bottom right (about 1110-1185, 790-910).
Walkable area: the open floor between the outer walls and furniture; the bed room joins the main room along its lower edge (about y 390-415).
Collision should follow furniture bases and walls, not every visible pixel.

## Notes for P4
- The existing Woodland scene W06 (`data/woodland/W06.json`) already uses `res://assets/environments/woodland/W06-hale-cabin.png` at 1672x941 with
  walkable polygons authored against that picture. Swapping to `hale_cabin_exterior.webp` is a one-line `picture` change but the walkable
  polygons, spawns and interactables would then be misaligned, so it was NOT done. Decide deliberately in P4.
- Imports: Godot generates `.import` files when the editor/`--import` runs.

## Figma art pass (2026-12-18, stored only, not wired)
From the Figma "Game" page, frame "Hale Cabin - Exterior". It is a TOP-DOWN kit, a different view from the three-quarter `hale_cabin_exterior.webp` above, so the two do not mix in one scene. No scene uses it; W06 is unchanged. Nothing was swapped or overwritten.

| File (under `res://assets/cabin/kit/`) | Size | Notes |
|---|---|---|
| `hale_cabin_kit_sheet.png` | 1536x1024 | The 24-sprite sheet with alpha. Some sprites carry a thin yellow/red fringe from the source; defringe before using on a dark background |
| `cabin_topdown.png` | 462x423 | Top-down cabin with lit windows and porch |
| `oak_occluder.png`, `ivy_canopy_occluder.png` | 252x302, 291x216 | Foreground occluders (canopy) |
| `crate_idle.png`, `crate_hover.png`, `crate_pulse.png`, `crate_done.png` | about 190x170 (pulse 192x223) | The rope crate in its four hotspot states (idle, hover, interactable pulse, completed with a check) |
| `icon_inspect.png`, `icon_document.png`, `icon_mechanism.png`, `icon_container.png` | 100x102 | Round hotspot icons |
| `ground_path_tile_small.png` | 361x356 | Grass tile with a dirt path (cut from the kit sheet) |
| `ground_path_tile_large.png` | 1233x1232 | Grass and dirt path ground tile (Figma name "House Front", but it is ground, not a house); black corners keyed out |
| `grass_tile.png` | 314x314 | Plain grass tile |
| `art_pass_board_reference.png` | 1536x1024 | "Image 10": an infographic board (a composed top-down cabin scene, five-layer breakdown, occluder previews, hotspot states). REFERENCE ONLY, not a finished exterior, so there is no `hale_cabin_exterior_v2` |

The remaining kit sprites (bushes, flowers, rocks, fence, logs, crate, barrel, firewood, grass tufts) are in the sheet and can be cut when needed.
"Image 16" is a mine and cave kit sheet (arched leaf door, timber mine frame, stalactites, stalagmites, rock piles, crates, barrels, sack, mine cart, rail), stored whole as `res://assets/environments/kit_reference/mine_cave_kit_sheet_opaque.png` (1774x887, the white and checker background is NOT removed). It has no slot yet (W21 cave, LATER).
