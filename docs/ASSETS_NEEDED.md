# Assets still needed

**Reconciliation (2026-12-17):** this file is the current merged view as of today. `docs/Evervale_Asset_List_Still_Needed.xlsx` and `docs/Evervale_Asset_List_Garden_Quest.xlsx` are older detail lists; they were not regenerated from this file. Where they disagree, this file wins; check anything that appears only in the spreadsheets before dropping it.

**Brought up to date 2026-12-28 after P4 to P8 were built** (rows about unbuilt missions, scenes and items corrected; section 8 added). The Figma panel below has not been updated.

Compiled 2026-12-17 from the repo (docs, data/*.json, data/woodland/*.json, assets/). Mirrored in the Figma file "Assessments", page Game,
section "11 Woodland Walk Map", panel "Assets still needed". When an item is delivered, strike it here first, then update Figma.

Priority: **NEXT** = wanted first (it stands out most in play; nothing blocks the game any more), **SOON** = needed within the current act,
**LATER** = polish. Owner: **Artist** or **Eng/Design** (a decision or code change, not art).

Sizes follow the existing assets: scene backgrounds 1672x941 (WebP or PNG), item icons 384x384 PNG with alpha, portraits as in `assets/portraits/<name>/`,
character sheets as in `assets/characters/npcs/`.

## Delivered recently (do NOT list as needed)


- Townsman and Townswoman walk sheets (Figma 399:11 and 400:32): 8 frames x 4 directions in `assets/characters/npcs/town_male_business_a_walk.png` and `town_female_shorts_walk.png`, plus one-frame idles. The Townswoman is now a purple cardigan and cream skirt (the id stays `townswoman_shorts`).
- Oliver walk and standing poses (owner sheets, 2026-12-22): eight directions x 8 frames of 300 x 667 in `assets/characters/oliver/walk_*` (from `docs/oliver_walk_sheet_reference.webp`), and one standing pose per direction in `assets/characters/oliver/idle/` (from `docs/oliver_turnaround_reference.webp`). The earlier realistic four-direction walk (Figma 401:36) is kept unwired in `assets/characters/oliver/alt_realistic_walk/`, and realistic standing poses (`docs/oliver_turnaround_reference_2.webp`) in `alt_realistic_idle/`. Still wanted: nothing for coverage; the walk sheet has a few uneven frames (south-west 1 and 2, north-east 3 to 5) and the standing poses are a little stockier than the walk, so a redraw pass would help if the owner wants it.
- Portraits of everyone who speaks, repainted in the style of the hooded woman (29 December 2026), 720 px high: Oliver, Amelia and Evelyn 16 pictures each; Henry, Rose, Elder Ashby, Townsman and Townswoman 12 each. Coco the cat, redrawn to go with Charlie: sitting, standing, and a walk of four steps.
- Townsman neutral and gesture portraits, Townswoman neutral portrait, and the photograph placeholder replacement (above).
- Elder Ashby and Rose sprites and portraits (Figma import). They still have NO walk art (see Characters). Rose portraits are in `assets/portraits/rose/` (11 expressions); her idle frames are in `assets/characters/npcs/rose/` and `rose_idle.png`.
- Hale cabin exterior and interior art (`assets/cabin/*.webp`; the interior is the picture of `HaleCabinInterior.tscn`, the exterior is stored only; see `docs/CABIN_ART_NOTES.md`).
- Noticeboard art (done).
- Story art from the Figma "Game" page (2026-12-18), stored under `assets/`: the five cabin photographs, front and back (`assets/items/photos/ph01..05_front/back.png`, cut-outs, about 390x350 native, smaller than the 1200x900 asked for); the eight Silas notebook pages (`assets/items/notebook/silas_page_1..8.png`, about 365x470); the unsent letter (`assets/items/letter_unsent.png`, 1109x1323); the Hale cabin top-down kit (`assets/cabin/kit/`, see `docs/CABIN_ART_NOTES.md`); and a mine/cave kit sheet (`assets/environments/kit_reference/`). Wired: the EV-PH-01 back, both sides of EV-PH-02 to 05, and the unsent letter. Stored only: the PH-01 front of this set, the notebook pages, the top-down kit and the mine sheet.
- Item icons: apple, honey jar, rope, stone (`assets/items/`). All four are defined in `data/items.json`; rope and stone are used in EV-MQ-009, apple and honey jar are taken in the kitchen and given to Coco (WP8).

## 1. Woodland scenes (art blockers for closed routes and missing pieces)

Closed routes are currently invisible polygons over the existing pictures (`data/woodland/<ID>.json`, `blockers`). Each needs real art placed over the picture.

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Overgrowth blocker, W02 east | IN THE GAME (29 December 2026): `blockers/w02_overgrowth.png`, made from the painting's own bushes by `tools/draw_overgrowth.gd` (1 January 2027; W05, W06 and W20 too) | PNG with alpha, about 260x220, drawn to match W02 lighting; add an "open" (cut back) state if it should animate | W02, blocker `W02_W12_overgrowth`, flag `woodland_deep_open` | DONE | Artist |
| Overgrowth blocker, W05 east | IN THE GAME (29 December 2026): `blockers/graded/w05_overgrowth_blocked.png` (this row was out of date) | PNG with alpha, about 260x220 | W05, blocker `W05_W07_overgrowth`, flag `woodland_deep_open` | DONE | Artist |
| Overgrowth blocker, W06 north | IN THE GAME (29 December 2026): `blockers/w06_overgrowth.png` (`tools/draw_overgrowth.gd`, 1 January 2027) | PNG with alpha, about 260x220 | W06, blocker `W06_W10_overgrowth`, flag `woodland_deep_open` | DONE | Artist |
| Thorn wall, W17 to W19 route | IN THE GAME (29 December 2026): `blockers/graded/w17_*` and `w19_*`, blocked and cleared (this row was out of date) | PNG with alpha, sized to the W17 blocker polygon | W17 / W19, flag `woodland_hidden_trail_open` | DONE | Artist |
| Hollow-route barrier, W20 to W21 | Blocker for the route at W20 (the cave mouth side) | PNG with alpha, sized to the W20 blocker polygon | W20 / W21, flag `woodland_hollow_open` (EV-MQ-011) | DONE (30 December 2026) | Artist |
| Boulder pile art, W10 east trail | Boulders that the miner's tool clears; blocker `W10_boulder_pile` at about (1560-1672, 330-420). Needs a cleared state | PNG with alpha, two states (blocked, cleared) | W10, flag `woodland_boulders_cleared` | DONE (30 December 2026) | Artist |
| Cleared-state art for existing tool blockers | IN THE GAME (30 December 2026): `blockers/w04_trunk_cleared.png`, `w05_ring_open.png`, `w16_thorns_cleared.png`; the ground, cut-outs and remarks change with them ("open" in `data/woodland/*.json`) | PNG with alpha | W04, W16, W05 | DONE (30 December 2026) | Artist |

## 2. Story and cabin

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Cabin photographs, five (front and back each) - **DELIVERED and wired; larger versions optional** | EV-PH-02 to 05 show both sides in the photo viewer and stand on the cabin mantel. EV-PH-01 keeps `ph01_front.png`: the Figma PH-01 front is a different picture (no watering can); decide which is canon. Details still wanted in them: section 8 | each about 1200x900 PNG, plus a back | `data/evidence.json` | LATER | Artist |
| Silas's notebook images - **DELIVERED as art (Figma), stored only** | Eight pages in `assets/items/notebook/`. Pages 4, 5 and 8 print the Hollow Witch title, "I believe she survived" and "the Hollow Witch is Arthur's daughter" in the image text: they break the reveal rule, so do not show them before the reveal (gate them or repaint neutral text). Low resolution next to `journal_spread.png`. The notebook in the game is text pages | PNG pages, as `journal_spread.png` | item `silas_notebook`, item viewer | SOON | Artist |
| ~~Unsent letter~~ - **DELIVERED and wired** | `assets/items/letter_unsent.png`, item `letter_unsent` and clue EV-CL-006 | PNG | cabin clock (P4) | DONE | Artist |
| Clock art | IN THE GAME (29 December 2026): `assets/cabin/props/wall_clock.png`; the hands are still drawn over it so that they can move | PNG with alpha, prop plus an optional close-up view | `scripts/hale_cabin_interior.gd` | DONE | Artist |
| Cabin foreground pieces, interior | The interior has one, the front door, cut from its own picture. The lantern is painted on the mantel and goes when Oliver takes it (30 December 2026). A table edge would help. The delivered top-down kit (`assets/cabin/kit/`) is a different view and does not fit; the exterior picture is not used, so it needs none | PNG layers over `hale_cabin_interior.webp` | `scripts/hale_cabin_interior.gd` | LATER | Artist |
| Elder props | IN THE GAME (30 December 2026): a tea table, a herb basket and a stool with his shawl and books beside him in the Town Square (`props` in `data/people.json`) | PNG with alpha | Elder Ashby scenes (EV-MQ-004 / P2) | DONE (30 December 2026) | Artist |
| Trail carved leaf | The carved leaf mark as scene art (today a glyph drawn in code) | PNG with alpha, to match W03/W05 bark | `docs/P3_CONTRACT.md`, `scripts/ui/symbol_puzzle.gd`, W03/W05 | DONE (30 December 2026) | Artist |
| Trail cache, closed and open | The hollow in the roots at the edge of W05, two states | PNG with alpha, two states | W05, `docs/P3_CONTRACT.md` | DONE (30 December 2026) | Artist |
| ~~Photograph placeholder replacement~~ - **DELIVERED (Figma), not wired** | New framed family photograph at `assets/items/photo_placeholder_new.png` (1113x988, transparent). Nothing loads `photo_placeholder.png` today (evidence.json only has a `placeholder: true` flag), so nothing was repointed; the old file stays. Owner to decide where it is used (it probably suits EV-PH-01 Hale family; `ph01_front.png` is untouched) | PNG | cabin photographs (above) | DONE | Artist |
| Symbol puzzle button art | IN THE GAME (30 December 2026): oak tiles in `assets/ui/puzzle/`: leaf, fence, lens, and a blank one under every other symbol | PNG with alpha, three buttons (optional pressed state) | `docs/P3_CONTRACT.md`, `scripts/ui/symbol_puzzle.gd` | DONE (30 December 2026) | Artist |
| Real partial cabin map image | IN THE GAME (29 December 2026): `assets/items/cabin_map_partial.png` | PNG, about 1200x900 | item `cabin_map_partial` | DONE | Artist |

## 3. Characters and portraits

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Hale family designs | **PORTRAITS DELIVERED (29 December 2026):** Arthur (8 expressions), his wife (4) and their daughter as a child (4), in the style of the cast. No scene loads them yet: when one of them speaks, add the folder to `PORTRAITS` in `scripts/scene_dialogue.gd`. The daughter as an adult is the hooded woman. Sprites are still needed if Arthur, his wife or the child appear in person | `assets/portraits/arthur/`, `hale_mother/`, `hale_daughter/` | `scripts/scene_dialogue.gd` | LATER (sprites) | Artist |
| Professor Silas Wren | **PORTRAITS DELIVERED (29 December 2026):** 8 expressions. **SPRITES IN THE GAME (1 January 2027):** `assets/characters/npcs/silas_wren_*.png` | `assets/portraits/silas/` | `scripts/scene_dialogue.gd` | DONE | Artist |
| Villain/antagonist design brief (internal, owner only) | Design brief and reference sheet for the antagonist. Internal note only: nothing here is player facing. Reveal rule: never name Mara, never call the daughter the Witch, never state the Hollow or the Unremembered as fact | reference sheet | story arc, P4 onward | LATER | Artist (after a story decision) |
| Elder Ashby walk art - **DELIVERED (29 December 2026)** | Four directions with his cane, `assets/characters/npcs/ashby_*.png`; see `docs/art_requests/REQUESTS.md` | sprite sheet | Elder Ashby | DONE | Artist |
| Rose walk art - **DELIVERED (29 December 2026)** | Four directions, `assets/characters/npcs/rose_west_*.png`; see `docs/art_requests/REQUESTS.md` | sprite sheet | Rose | DONE | Artist |
| Rose licensed idle sheet | The earlier 28-frame licensed idle sheet was replaced by the Figma 19-frame import (`rose_idle.png` is now 1843x91, 19 frames; the earlier sheet is not in git). Regenerate it only if the licensed frames are still wanted (needs the owner's NPC rpgmvp files; the licensed exception in CLAUDE.md) | decrypted PNG, same pipeline as `assets/characters/npcs/` | Rose | LATER | Eng (owner supplies the rpgmvp) |
| Townsman portrait set - **DELIVERED (29 December 2026)** | 12 expressions in the style of the cast | `assets/portraits/townsman/` | `scripts/scene_dialogue.gd` | DONE | - |
| Townswoman portrait set - **DELIVERED (29 December 2026)** | 12 expressions in the style of the cast | `assets/portraits/townswoman/` | `scripts/scene_dialogue.gd` | DONE | - |
| Charlie the pet art | IN THE GAME (29 December 2026): lying down, belly rub, sitting, standing, and a walk in four directions | strips of 300 x 260 cells in `assets/characters/charlie/` | `scripts/dog_sprite.gd`, `scripts/home_pets.gd` | DONE | - |
| Remaining cast without art | In `data/characters.json` with no sprite or portrait: George Miller, Nora Ellis, Margaret Whitmore, Thomas Reed, Eleanor Finch, Samuel Carter, Clara Westwood, Daniel Foster. Only the ones that appear on screen need art; confirm which | portrait set and a sprite sheet each (the licensed townsperson sprites may serve as the sprite) | `data/characters.json` | LATER | Artist / Eng-Design triage |

## 4. Items and icons

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Old saw (`clearing_tool`) | IN THE GAME (1 January 2027): `tools/draw_saw.gd`, from the painted billhook it replaces | 384x384 PNG | `data/items.json` `clearing_tool` | DONE | Artist |
| Miner's tool icon | IN THE GAME (29 December 2026): painted | 384x384 PNG | `miners_tool` | DONE | Artist |
| Machete icon | IN THE GAME (29 December 2026): painted | 384x384 PNG | `machete` | DONE | Artist |
| Trail Cache Key icon | IN THE GAME (29 December 2026): painted | 384x384 PNG | `trail_cache_key` | DONE | Artist |
| Old seed packet icon | IN THE GAME (29 December 2026): painted | 384x384 PNG | `seed_packet_old` | DONE | Artist |
| ~~Item definitions: apple, honey jar, rope, stone~~ - **DONE** | Defined with their delivered icons | none | `data/items.json` | DONE | Eng/Design |

## 5. UI and menus

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Filigree border and crest art for the title panels | IN THE GAME (30 December 2026): painted corners, crests and bottom ornament in `assets/ui/title/`, placed by `title_frame.gd` | 9-slice PNG with alpha plus a crest PNG | `scripts/ui/title_frame.gd`, `title_panels.gd`; reference `docs/title_menu_reference.png` | DONE (30 December 2026) | Artist |
| Blurred-backdrop treatment | Backdrop blur/dim behind menus and dialogue (the old `dialogue_backdrop.gdshader` was removed); decide shader vs pre-baked art | shader or 1672x941 baked layer | pause menu, title panels, dialogue | LATER | Eng/Design (art if baked) |

## 6. Audio and fonts

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Sounds: nature, steps, doors, pets, menus | The list, with links, is in `docs/SOUNDS_TO_DOWNLOAD.md` (free CC0 recordings). The music is made: `assets/audio/music/` | WAV | every scene | SOON | Project owner downloads, Eng places |
| Runic title font | Title face with a runic flavour. The game uses system fonts (Gabriola, Sitka, Palatino...) that may not exist on other machines | TTF or OTF, licensed for embedding | `scripts/ui/title_style.gd` `FONT_NAMES` | LATER | Artist / Eng (licence) |
| Embedded body font | Bundle a body font so the look does not depend on installed fonts | TTF or OTF, licensed | `title_style.gd` | LATER | Eng/Design |

## 7. Decisions and engineering (not art)

| Item | What | Used in | Priority | Owner |
|---|---|---|---|---|
| Real credits names | `data/credits.json` still says "(add names)" under Game design and story, Art and Code | title Credits page | SOON | Owner |
| ~~Cabin P4 scope~~ - **DECIDED** | W06 keeps its own picture; `hale_cabin_exterior.webp` is not used | `docs/P4_CONTRACT.md` | DONE | Eng/Design |
| ~~W21 mouth destination~~ - **DECIDED** | After the ending it leads into the existing `CaveInterior.tscn`. Still open: the cave leaves by its own exit, not back to W21 | `scripts/cave_mouth.gd` | DONE | Eng/Design |
| ~~Missions EV-MQ-006 to 011~~ - **DONE** | All are in `data/missions.json` and playable; their words are placeholders for the owner to replace | `docs/P4_CONTRACT.md` to `docs/P8_CONTRACT.md` | DONE | Owner (words) |
| Tool pick-ups | `miners_tool` is found in W13 (EV-MQ-009) and `machete` in W14 (EV-MQ-010). `clearing_tool`, the old saw, is found in W03 (EV-MQ-005) | `data/items.json`, Woodland | LATER | Eng/Design |
| Walkable polygon review for W07 to W21 | 18 scenes were verified by data checks only, not with the overlay drawn | `data/woodland/` | SOON | Eng |
| Chapter titles | HUD chapter titles in `data/hud.json` are placeholders until the story's chapter names are given. They are shown as a title card since 2 January 2027 (`scripts/ui/chapter_card.gd`) | `data/hud.json` | LATER | Owner / Eng-Design |
| Placeholder dialogue copy | Lines in `data/map_events.json`, `data/our_new_home.json` and `data/home_pets.json` are placeholders until the real words are written | those files | LATER | Owner / Eng-Design |
| Road lock order | The order in which the town roads unlock is a placeholder until story canon fixes it (`docs/DESIGN_DELTA.md` line 81, `data/road_locks.json`) | `data/road_locks.json` | LATER | Eng/Design |
| Texture imports | Run the Godot import after new art lands so `.import` files exist | project | with each delivery | Eng |

## 8. Placeholders drawn in code for P4 to P8

Everything here works in the game today with a simple drawing or the generic inventory icon. From the plan, sections 4.3, 5 and 6, and from what was built after it.

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| The hooded woman, and the daughter with her hood down | IN THE GAME (29 December 2026): her walk, the standing and seated figures, and the hooded portrait. The hood-down portrait stays in `docs/art_requests/woman_unhooded.png`: she has no line of her own with her hood down | sprite sheet as `npcs/`, portrait set | W20, Town square, the ending | DONE | Artist |
| Broken bridge | IN THE GAME (28 December 2026): the broken deck and three loose planks. The mended bridge is the scene's own picture. A visibly repaired deck only if wanted | PNG with alpha to match W12 | `scripts/river_crossing.gd` | LATER | Artist |
| Dark gap under the boulder | The three stones are IN THE GAME (28 December 2026). Still drawn in code: the gap under the boulder by the bank | PNG with alpha to match W12 | `scripts/river_crossing.gd` | LATER | Artist |
| Five memory plants | IN THE GAME (28 December 2026): in the woods, the cutting tray, the pressing stand, the five beds and the satchel. The puzzle tiles still have their own drawn symbols | five PNG with alpha | `scripts/living_garden.gd`, `memory_tray.gd`, `finale.gd` | LATER | Artist |
| Cutting tray, pressing stand, recess | IN THE GAME (29 December 2026): `assets/environments/woodland/props/garden_tray.png`, `pressing_stand*.png`, `wall_hollow.png` | PNG with alpha | `memory_tray.gd`, `living_garden.gd` | DONE | Artist |
| Five beds in the old garden | IN THE GAME (29 December 2026): `props/garden_bed.png`; the plants are drawn on it | PNG with alpha to match W20 | `scripts/finale.gd` | DONE | Artist |
| Lanterns | IN THE GAME (29 December 2026): the standing lantern of the square, `props/lantern_lit.png`. The one Oliver carries has an icon; in his hand it is still only its light | PNG with alpha, unlit and lit | `lantern_evening.gd`, `finale.gd` | DONE | Artist |
| The tall shape | IN THE GAME (1 January 2027): two poses in `assets/characters/forest_spirit/` and a close-up in `assets/portraits/forest_spirit/`, cut with `tools/cut_spirit.gd`. Its breath, `assets/audio/spirit.wav`, is composed by `tools/compose_spirit.mjs` | PNG with alpha | `scripts/forest_spirit.gd` | DONE | Artist |
| Cabinet for the cabin | IN THE GAME (30 December 2026): `assets/cabin/props/cabinet.png`, over the painted chest | PNG over `hale_cabin_interior.webp` | `scripts/hale_cabin_interior.gd` | DONE (30 December 2026) | Artist / Owner |
| Frames on the mantel | IN THE GAME (29 December 2026): `assets/cabin/props/frame_small.png` and `frame_square.png` | PNG with alpha | `scripts/hale_cabin_interior.gd` | DONE | Artist |
| Item icons | IN THE GAME (29 December 2026): all painted, `assets/items/` | 384x384 PNG each | `data/items.json` | DONE | Artist |
| Locket, child's drawing, specimen list, Silas's last letter | IN THE GAME (29 December 2026): `locket_open.png`, `child_drawing_large.png`, `specimen_list_large.png`, `letter_last.png` in `assets/items/` | PNG as `letter_unsent.png` | item viewer, journal | DONE | Artist |
| Small events (WP8) | The bottle is IN THE GAME (30 December 2026, `woodland/props/note_bottle.png`). Still drawn in code: a lantern's glow far up the trail (W06). Was: that glow, and a bottle with a note at the water's edge by the dock (W13) | PNG with alpha to match the pictures | `scripts/ambient_events.gd` | LATER | Artist |
| Puzzle tiles | Clock marks, moon, wave, plants and the evidence tiles; drawn in code | PNG with alpha | `scripts/ui/puzzle_glyphs.gd` | LATER | Artist |
| Photograph details | PH-02: a figure in the cottage window, if wanted. PH-03: a date in the notebook, and the plant's roots curling in the trail mark. PH-04: three carved stones by the girl, an opening under the bank reflected in the water, and "moon, leaf, wave" in pencil on the back. PH-05: an old tree near the cabin, and the pencilled date on the back. The text tells the pencilled lines until then | repaint of the delivered pictures | `data/evidence.json` | LATER | Artist |
