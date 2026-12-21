# Garden quest art: sources, outputs and wiring contract

Sources: the owner's generated sheets in `assets/generated/garden_quest_topdown/` (GQ-01 to GQ-20; `GQ-17_coco_topdown_sprite_sheet_v2.png`
replaces the first Coco sheet). They are multi-image sheets, much too large, and carry background-removal fringes (yellow/red/magenta
speckle, grey halo blobs, baked glows). `scripts/slice_garden_assets.gd` (run headless) cuts, cleans and resizes them into the files below.
The sources are never edited or deleted. Drafts in `assets/generated/garden_quest/` are superseded; ignore them.

The world is **top-down** (like the Forest). The cottage front garden picture is oblique, so the top-down plot and flower pieces will
look a little flat there; that is accepted for now.

## Output files (all PNG with alpha unless noted; sizes are the delivered pixel sizes, longest side)

| Output | From | Size |
|---|---|---|
| `assets/items/garden_bluebell.png`, `garden_daisy.png`, `garden_lavender.png` | GQ-05 bouquets | 128x128 (padded square) |
| `assets/items/garden_watering_can.png` | GQ-04, the right-hand (3/4) can | 128x128 |
| `assets/environments/garden/community_garden.webp` (opaque) | GQ-01 with the painted-in watering can (left bed, about x 190-290, y 520-600) removed | 1672x941 |
| `assets/environments/garden/shed_closed.png`, `shed_open.png` | GQ-02, GQ-03: shed only (no barrel or crates), halo removed, scaled so the **roof is 245 px wide** (it overlays the shed painted into GQ-01 at about x 1100-1345, y 70-275); same canvas and anchor for both | 246 x 235 (roof at (1,2); the open version's door gap spans x 49-215) |
| `flower_patch_bluebell.png`, `flower_patch_daisy.png`, `flower_patch_lavender.png` and `..._picked.png` (6 files) | GQ-06 | about 170 wide |
| `mud_footprints.png`, `mud_patch.png` | GQ-07 | about 240 and 330 wide |
| `fabric_paper.png`, `carved_tree.png` | GQ-08, GQ-09 normal versions only (the lit versions have unclean glows: use code glints) | about 130 and 220 wide |
| `plot_dry.png`, `plot_watered.png`, `plot_sprout.png` | GQ-12 | about 200 wide |
| `planted_bluebell.png`, `planted_daisy.png`, `planted_lavender.png` | GQ-13 top row | about 110 wide |
| `pots_pair.png`, `planter_box.png`, `flower_border_lights.png` | GQ-13 bottom row | about 120, 110, 260 wide |
| `pot_pink.png`, `pot_white.png`, `house_sign.png`, `string_lights.png` | GQ-14 | about 90, 90, 120, 150 wide |
| (all of the `garden/` files above are in) `assets/environments/garden/` | | |
| `assets/ui/symbols/symbol_emblem.png`, `symbol_bark.png`, `symbol_paper.png` | GQ-10 | 512x512 |
| `assets/items/clue_footprints.png`, `clue_fabric.png`, `clue_tree.png` | GQ-11 cards | about 300 x 390. **Provisional: GQ-11 is being redone** (fabric colour, symbol and footprint size are inconsistent with the props) |
| `assets/ui/hud/Panels/journal_panel.png`, `journal_bar.png`, `journal_bar_hover.png`, `journal_bar_selected.png`, `journal_crest.png` | GQ-15, extracted from the glow background | panel about 700 wide, bars about 400 wide |
| `assets/ui/hud/Icons/icon_map_pin.png` | GQ-16 | 96 px tall (glow trimmed small) |
| `assets/characters/coco_walk/coco_walk_<dir>_<0|1>.png`, dir = south, east, north, west | GQ-17 v2 (columns south, east, north, west; row 1 is frame 0, row 2 is frame 1) | 128 px longest side, all frames the same canvas so they do not jitter |
| `assets/portraits/henry/neutral.png`, `smile.png`, `thinking.png` | GQ-20 | 272 x 290 (the size of the other portraits) |
| `assets/ui/overlay_night.png`, `overlay_morning.png` (opaque) | GQ-18 halves | 960x540. They are mostly white with coloured edges: use them with a **multiply** blend (white is neutral) |

## Rules for the wiring parts

- Always load the processed outputs, never the sheets in `assets/generated/`.
- Keep a code fallback only where a texture may be missing; do not leave the old code-drawn art in when the texture exists.
- No `class_name` in new scripts (a parallel import would race). New image files go through the slicer; do not add images by hand.
- Coordinates in this file refer to the picture sizes above; read the pictures before placing anything.
