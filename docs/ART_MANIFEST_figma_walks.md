# Art manifest: assets imported from the Figma "Game" page (walks, portraits, photograph)

Figma file `zdmbvR7FRBB8zpncBRVXy9`, page Game (229:80). Owner-supplied. Imported 2026-12-22.
AI-generated: unknown (owner to fill). Licence / provenance of the artist: owner to fill.
Other sections (NPC walks, portraits, photograph) are added by their own importers.

## Oliver walk and standing poses (owner sheets, 2026-12-22; supersedes the Figma 401:36 import)

The owner's labelled chibi sheets replaced the realistic four-direction walk imported earlier the same day.
AI-generated: unknown (owner to fill). Licence / provenance of the artist: owner to fill.

- Sources (all owner-supplied, kept in `docs/`):
  - `docs/oliver_walk_sheet_reference.webp`: 1145 x 1374, real alpha, 8 rows x 8 frames. Rows top to bottom: Back (north), Back-Right
    (north_east), Right (east), Front-Right (south_east), Front (south), Front-Left (south_west), Left (west), Back-Left (north_west).
    Label boxes at the left (x < 150) are excluded. Frame boxes come from the alpha gutters (alpha > 0.1): 8 clean column ranges per row.
  - `docs/oliver_turnaround_reference.webp` ("sheet A"): 1774 x 887, opaque, baked near-white checker; 8 labelled standing poses (chibi, same
    style as the walk). Used for the standing poses. Label boxes (below y 650) cropped away.
  - `docs/oliver_turnaround_reference_2.webp` ("sheet B"): 1536 x 1024, opaque, baked checker; 8 unlabelled standing poses, realistic
    proportions (top row: back-left, back, back-right, right profile; bottom row: front-left, front, front-right, left profile).
    Stored unwired in `assets/characters/oliver/alt_realistic_idle/`.
- Build (throwaway Godot headless script, not in the repo):
  - Walk: per frame, alpha below 0.15 cleared, specks removed, edge colour taken from opaque neighbours, Lanczos on premultiplied alpha.
    One scale per direction (median frame height of that direction set to 495 px; scales 3.24 to 3.52, because the source figures differ
    up to 9 percent in height from row to row). Three frames whose figure was drawn more than 4 percent shorter than its row (north_east
    frame 4 x1.05, south_west frame 2 x1.08) were enlarged to the row's height. Lowest opaque row (alpha > 0.5) of every frame on row 640;
    torso centre (rows 30 to 60 percent of the figure) on x 150. Frames are 300 x 667 (the widest stride reaches 143 px left and 142 px
    right of the anchor, so the original width fits). Each direction's order is rotated so frame 0 is the pose with the narrowest legs
    (source column: north 2, north_east 7, east 6, south_east 0, south 2, south_west 4, west 5, north_west 7); the cycle is the source order
    rotated, so it loops as the source does.
  - Standing poses: background flood-filled from the border (8-connected, near-neutral and bright), edge pixels un-blended against the
    background, near-white leftovers within 3 px of it removed, one scale for all eight (1.0855, front pose 495 px tall; heights 494 to 503),
    same anchor as the walk. Sheet B the same way (scale 1.112, heights 484 to 495).
- Files written (existing files were backed up first; originals of the four cardinal folders were already in the backup):
  - `assets/characters/oliver/walk_<dir>/frame_00..07.png` and `walk_<dir>.png` (2400 x 667) for all eight directions
  - `assets/characters/oliver/idle/idle_<dir>.png` (new), `alt_realistic_idle/idle_<dir>.png` (new, unwired)
  - `assets/characters/oliver/alt_realistic_walk/walk_{south,west,east,north}/` (the realistic 480 x 667 import moved here, unwired, has a `.gdignore`)
  - `data/oliver_animations.json`: eight entries, each with its own strip, `idle_file`, frame_width 300; fps 12 (unchanged)
- Backups: `assets/_backup_pre_figma_walks/characters/oliver/walk_{south,west,east,north}/` (the original chibi files) and
  `walk_{south_east,south_west,north_east,north_west}/` (the original diagonals, backed up now), and
  `assets/_backup_pre_figma_walks/data/oliver_animations.json`. The backup folder has a `.gdignore`.
- Code: `scripts/character_sprite.gd` reads an optional `idle_file` per animation and stands in that pose when the figure stops
  (animation `walk_<dir>_idle`); entries without it (Amelia, Evelyn) behave as before.
  Tests: `tests/oliver_8dir_test.gd` (new), `tests/oliver_walk_test.gd` (expectations updated).
- Known art issues: the standing poses (sheet A) are a little stockier than the walk frames, so there is a small change of build when he
  stops; the walk is upscaled about 3.4x (the source figures are only about 145 px tall) so it is softer than the standing poses;
  south_west frames 1 and 2 and north_east frames 3 to 5 are drawn uneven in the source sheet.

## Townsman and Townswoman walks (Figma 399:14 / 399:11 "Townsman walk", 400:34 / 400:32 "Towmswoman Walk")

- Source: native image fills, 1713 x 918 each, real alpha, 4 rows x 8 columns (rows front, left, right, back; no diagonals).
- Build: throwaway Godot headless script (not in the repo). Per cell: alpha below 0.4 cleared, loose red specks removed
  (only connected pieces of at least 250 px and 2.5% of the biggest piece kept), partial-alpha edge colour taken from interior
  neighbours (no red/yellow fringe on dark or light), one scale per row so the figure matches the old sheets' heights
  (front and back 85 px, sides 76 px; Lanczos on premultiplied alpha), feet on pixel row 89 of 91, head centred in the
  97 px cell. Order rotated so frame 0 is the narrowest front passing pose (Townsman source column 1, Townswoman column 4).
- Files (originals backed up first): `assets/characters/npcs/town_male_business_a_walk.png` and `_idle.png`,
  `town_female_shorts_walk.png` and `_idle.png`. Walk sheets are 776 x 364 (8 columns); idle is one 97 x 91 frame, equal to
  walk frame 0 of the down row, so there is no pop. The new sheets have no idle animation or ground shadow.
- Code: `scripts/npc_sprite.gd` reads the walk column count from the sheet width (older 679 px sheets still give 7).
  `tests/npc_wander_test.gd` expectations changed to 1 idle frame and 8 walk frames.
- Backups: `assets/_backup_pre_figma_walks/characters/npcs/` (the four PNGs and their .import files) and
  `assets/_backup_pre_figma_walks/scripts/` (npc_sprite.gd, scene_dialogue.gd as they were before this import).

## Portraits and photograph (Figma 399:7 "Townsman Potrait", 400:19 "Towmswoman Portrait", 399:3 "image 23")

- Townsman (1024 x 1536, opaque baked checker keyed out): two full-body poses cropped head to waist, scaled to 384 x 497.
  Left pose (hat at chest) is `assets/portraits/townsman/neutral.png`, right pose (tipping hat) is `gesture.png`.
- Townswoman (1536 x 1024 design sheet, real alpha with red fringe): the large bust, cropped to portrait aspect without
  distortion, alpha cleaned, scaled to 384 x 497 as `assets/portraits/townswoman/neutral.png`. The six small head
  expressions on the sheet were not imported (about 205 px tall, would need 1.9x upscaling).
- `scripts/scene_dialogue.gd` PORTRAITS now has Townsman and Townswoman; missing emotions fall back to neutral (existing code).
- Photograph (1536 x 1024, baked checker keyed out, cropped to the frame): `assets/items/photo_placeholder_new.png`
  (1113 x 988). Not wired anywhere (no slot loads the old `photo_placeholder.png`); the old file is kept.
- Test: `tests/figma_walks_test.gd`.
- AI-generated status and licence: unknown, owner to fill. The Townsman and Townswoman designs differ from the old licensed
  townsperson sprites; the Townswoman is no longer "shorts".
