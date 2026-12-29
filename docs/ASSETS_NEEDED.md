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
| Overgrowth blocker, W02 east | Dense brush across the east road mouth, about (1530, 325). Look spot `W02_east_road` at (1440, 340) | PNG with alpha, about 260x220, drawn to match W02 lighting; add an "open" (cut back) state if it should animate | W02, blocker `W02_W12_overgrowth`, flag `woodland_deep_open` | NEXT | Artist |
| Overgrowth blocker, W05 east | Same family, at about (1535, 430). Look spot `W05_east_path` at (1430, 440) | PNG with alpha, about 260x220 | W05, blocker `W05_W07_overgrowth`, flag `woodland_deep_open` | NEXT | Artist |
| Overgrowth blocker, W06 north | Same family, at about (1460, 135). Look spot `W06_north_trail` at (1430, 230) | PNG with alpha, about 260x220 | W06, blocker `W06_W10_overgrowth`, flag `woodland_deep_open` | NEXT | Artist |
| Thorn wall, W17 to W19 route | Blocker for the hidden trail, W17 side (the W19 end shows it too) | PNG with alpha, sized to the W17 blocker polygon | W17 / W19, flag `woodland_hidden_trail_open` | SOON | Artist |
| Hollow-route barrier, W20 to W21 | Blocker for the route at W20 (the cave mouth side) | PNG with alpha, sized to the W20 blocker polygon | W20 / W21, flag `woodland_hollow_open` (EV-MQ-011) | SOON | Artist |
| Boulder pile art, W10 east trail | Boulders that the miner's tool clears; blocker `W10_boulder_pile` at about (1560-1672, 330-420). Needs a cleared state | PNG with alpha, two states (blocked, cleared) | W10, flag `woodland_boulders_cleared` | SOON | Artist |
| Cleared-state art for existing tool blockers | W04 trunk (`clearing_tool`), W16 thorns (`machete`), W05/W15 ring: confirm each has a cleared picture or accept a fade-out | PNG with alpha | W04, W16, W05 | SOON | Artist |

## 2. Story and cabin

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Cabin photographs, five (front and back each) - **DELIVERED and wired; larger versions optional** | EV-PH-02 to 05 show both sides in the photo viewer and stand on the cabin mantel. EV-PH-01 keeps `ph01_front.png`: the Figma PH-01 front is a different picture (no watering can); decide which is canon. Details still wanted in them: section 8 | each about 1200x900 PNG, plus a back | `data/evidence.json` | LATER | Artist |
| Silas's notebook images - **DELIVERED as art (Figma), stored only** | Eight pages in `assets/items/notebook/`. Pages 4, 5 and 8 print the Hollow Witch title, "I believe she survived" and "the Hollow Witch is Arthur's daughter" in the image text: they break the reveal rule, so do not show them before the reveal (gate them or repaint neutral text). Low resolution next to `journal_spread.png`. The notebook in the game is text pages | PNG pages, as `journal_spread.png` | item `silas_notebook`, item viewer | SOON | Artist |
| ~~Unsent letter~~ - **DELIVERED and wired** | `assets/items/letter_unsent.png`, item `letter_unsent` and clue EV-CL-006 | PNG | cabin clock (P4) | DONE | Artist |
| Clock art | The wall clock's face and hands are drawn in code over the interior picture, in a circle of 21 px at (728, 222) | PNG with alpha, prop plus an optional close-up view | `scripts/hale_cabin_interior.gd` | SOON | Artist |
| Cabin foreground pieces, interior | The interior has one, the front door, cut from its own picture. A table edge and a lit or unlit lantern for the mantel would help. The delivered top-down kit (`assets/cabin/kit/`) is a different view and does not fit; the exterior picture is not used, so it needs none | PNG layers over `hale_cabin_interior.webp` | `scripts/hale_cabin_interior.gd` | LATER | Artist |
| Elder props | Props tied to Elder Ashby (for example a walking stick, a bench or a basket) | PNG with alpha | Elder Ashby scenes (EV-MQ-004 / P2) | SOON | Artist |
| Trail carved leaf | The carved leaf mark as scene art (today a glyph drawn in code) | PNG with alpha, to match W03/W05 bark | `docs/P3_CONTRACT.md`, `scripts/ui/symbol_puzzle.gd`, W03/W05 | SOON | Artist |
| Trail cache, closed and open | The hollow in the roots at the edge of W05, two states | PNG with alpha, two states | W05, `docs/P3_CONTRACT.md` | SOON | Artist |
| ~~Photograph placeholder replacement~~ - **DELIVERED (Figma), not wired** | New framed family photograph at `assets/items/photo_placeholder_new.png` (1113x988, transparent). Nothing loads `photo_placeholder.png` today (evidence.json only has a `placeholder: true` flag), so nothing was repointed; the old file stays. Owner to decide where it is used (it probably suits EV-PH-01 Hale family; `ph01_front.png` is untouched) | PNG | cabin photographs (above) | DONE | Artist |
| Symbol puzzle button art | Three button faces for the symbols: carved leaf, fence and lens. Today they are drawn in code | PNG with alpha, three buttons (optional pressed state) | `docs/P3_CONTRACT.md`, `scripts/ui/symbol_puzzle.gd` | SOON | Artist |
| Real partial cabin map image | Half a hand-drawn map, trail east through the clearing, rest torn. Currently reuses `letter_arthur.webp` | PNG, about 1200x900 | item `cabin_map_partial` | SOON | Artist |

## 3. Characters and portraits

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Hale family designs | Arthur, his wife, and their daughter as a child (the photograph) and as an adult: reference sheets, then sprites and portraits where they appear. Arthur and Evelyn portraits exist; the wife and the child do not. The daughter as an adult is a placeholder figure in W20, the square and the ending | reference sheet plus portrait set | `data/characters.json`, EV-PH-01 | NEXT (P4) | Artist |
| Professor Silas Wren | Design is only a single portrait (`assets/portraits/Professor silas wren.png`). Needs a sprite sheet and an expression set if he appears in person | sprite sheet as `npcs/`, portrait set | `data/characters.json` | SOON | Artist |
| Villain/antagonist design brief (internal, owner only) | Design brief and reference sheet for the antagonist. Internal note only: nothing here is player facing. Reveal rule: never name Mara, never call the daughter the Witch, never state the Hollow or the Unremembered as fact | reference sheet | story arc, P4 onward | LATER | Artist (after a story decision) |
| Elder Ashby walk art - **DELIVERED (29 December 2026)** | Four directions with his cane, `assets/characters/npcs/ashby_*.png`; see `docs/art_requests/REQUESTS.md` | sprite sheet | Elder Ashby | DONE | Artist |
| Rose walk art - **DELIVERED (29 December 2026)** | Four directions, `assets/characters/npcs/rose_west_*.png`; see `docs/art_requests/REQUESTS.md` | sprite sheet | Rose | DONE | Artist |
| Rose licensed idle sheet | The earlier 28-frame licensed idle sheet was replaced by the Figma 19-frame import (`rose_idle.png` is now 1843x91, 19 frames; the earlier sheet is not in git). Regenerate it only if the licensed frames are still wanted (needs the owner's NPC rpgmvp files; the licensed exception in CLAUDE.md) | decrypted PNG, same pipeline as `assets/characters/npcs/` | Rose | LATER | Eng (owner supplies the rpgmvp) |
| Townsman portrait set - **PARTLY DELIVERED (Figma): neutral and gesture** | `assets/portraits/townsman/neutral.png` and `gesture.png` (384x497, from the two poses of Figma 399:7); `PORTRAITS` has the entry and every other emotion falls back to neutral. He is bearded (canon is the Figma image). Still missing: smile, happy, laughing, thinking, surprised, worried, sad, warm, wince | `assets/portraits/townsman/`, same expression set as `elder_ashby/` | `data/people.json` `townsman_business` | SOON | Artist |
| Townswoman portrait set - **PARTLY DELIVERED (Figma): neutral only** | `assets/portraits/townswoman/neutral.png` (384x497, bust from Figma 400:19); `PORTRAITS` has the entry and every other emotion falls back to neutral. The Figma sheet also has six small head expressions (calm smile, laughing, surprised, uncertain, thinking, content) that are too small to use at portrait size; bust-framed versions are still wanted: smile, happy, laughing, thinking, surprised, worried, sad, warm, gesture, wince | `assets/portraits/townswoman/` | `data/people.json` `townswoman_shorts` | SOON | Artist |
| Charlie the pet art | IN THE GAME (29 December 2026): lying down, belly rub, sitting, standing, and a walk in four directions | strips of 300 x 260 cells in `assets/characters/charlie/` | `scripts/dog_sprite.gd`, `scripts/home_pets.gd` | DONE | - |
| Remaining cast without art | In `data/characters.json` with no sprite or portrait: George Miller, Nora Ellis, Margaret Whitmore, Thomas Reed, Eleanor Finch, Samuel Carter, Clara Westwood, Daniel Foster. Only the ones that appear on screen need art; confirm which | portrait set and a sprite sheet each (the licensed townsperson sprites may serve as the sprite) | `data/characters.json` | LATER | Artist / Eng-Design triage |

## 4. Items and icons

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Clearing tool icon | Placeholder `icon_inventory.png` | 384x384 PNG | `data/items.json` `clearing_tool` | SOON | Artist |
| Miner's tool icon | Placeholder | 384x384 PNG | `miners_tool` | SOON | Artist |
| Machete icon | Placeholder | 384x384 PNG | `machete` | LATER | Artist |
| Trail Cache Key icon | EV-IT-021, placeholder. A leaf, a fence and a lens are scratched on its bow | 384x384 PNG | `trail_cache_key` | SOON | Artist |
| Old seed packet icon | Placeholder (reuses `garden_daisy.png`) | 384x384 PNG | `seed_packet_old` | LATER | Artist |
| ~~Item definitions: apple, honey jar, rope, stone~~ - **DONE** | Defined with their delivered icons | none | `data/items.json` | DONE | Eng/Design |

## 5. UI and menus

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Filigree border and crest art for the title panels | Ornamental frame and crest to replace the code-drawn panel borders | 9-slice PNG with alpha plus a crest PNG | `scripts/ui/title_frame.gd`, `title_panels.gd`; reference `docs/title_menu_reference.png` | LATER | Artist |
| Blurred-backdrop treatment | Backdrop blur/dim behind menus and dialogue (the old `dialogue_backdrop.gdshader` was removed); decide shader vs pre-baked art | shader or 1672x941 baked layer | pause menu, title panels, dialogue | LATER | Eng/Design (art if baked) |

## 6. Audio and fonts

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Menu sounds | Open, close, click, save. `assets/audio/` has only `radio_static.wav` and `start_ambient.ogg` | short OGG (under 1 s), four files | title and pause menus, save screen | SOON | Artist (audio) |
| Runic title font | Title face with a runic flavour. The game uses system fonts (Gabriola, Sitka, Palatino...) that may not exist on other machines | TTF or OTF, licensed for embedding | `scripts/ui/title_style.gd` `FONT_NAMES` | LATER | Artist / Eng (licence) |
| Embedded body font | Bundle a body font so the look does not depend on installed fonts | TTF or OTF, licensed | `title_style.gd` | LATER | Eng/Design |

## 7. Decisions and engineering (not art)

| Item | What | Used in | Priority | Owner |
|---|---|---|---|---|
| Real credits names | `data/credits.json` still says "(add names)" under Game design and story, Art and Code | title Credits page | SOON | Owner |
| ~~Cabin P4 scope~~ - **DECIDED** | W06 keeps its own picture; `hale_cabin_exterior.webp` is not used | `docs/P4_CONTRACT.md` | DONE | Eng/Design |
| ~~W21 mouth destination~~ - **DECIDED** | After the ending it leads into the existing `CaveInterior.tscn`. Still open: the cave leaves by its own exit, not back to W21 | `scripts/cave_mouth.gd` | DONE | Eng/Design |
| ~~Missions EV-MQ-006 to 011~~ - **DONE** | All are in `data/missions.json` and playable; their words are placeholders for the owner to replace | `docs/P4_CONTRACT.md` to `docs/P8_CONTRACT.md` | DONE | Owner (words) |
| Tool pick-ups | `miners_tool` is found in W13 (EV-MQ-009) and `machete` in W14 (EV-MQ-010). Nothing gives `clearing_tool` yet; no story needs it | `data/items.json`, Woodland | LATER | Eng/Design |
| Walkable polygon review for W07 to W21 | 18 scenes were verified by data checks only, not with the overlay drawn | `data/woodland/` | SOON | Eng |
| Chapter titles | HUD chapter titles in `data/hud.json` are placeholders until the story's chapter names are given | `data/hud.json` | LATER | Owner / Eng-Design |
| Placeholder dialogue copy | Lines in `data/map_events.json`, `data/our_new_home.json` and `data/home_pets.json` are placeholders until the real words are written | those files | LATER | Owner / Eng-Design |
| Road lock order | The order in which the town roads unlock is a placeholder until story canon fixes it (`docs/DESIGN_DELTA.md` line 81, `data/road_locks.json`) | `data/road_locks.json` | LATER | Eng/Design |
| Texture imports | Run the Godot import after new art lands so `.import` files exist | project | with each delivery | Eng |

## 8. Placeholders drawn in code for P4 to P8

Everything here works in the game today with a simple drawing or the generic inventory icon. From the plan, sections 4.3, 5 and 6, and from what was built after it.

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| The hooded woman, and the daughter with her hood down | The figures are in the game: hood up with an eight-direction walk, hood down standing and seated. Still to do: the two portraits, drawn and saved in `docs/art_requests/`, are not wired in | sprite sheet as `npcs/`, portrait set | W20, Town square, the ending | NEXT | Artist |
| Broken bridge | IN THE GAME (28 December 2026): the broken deck and three loose planks. The mended bridge is the scene's own picture. A visibly repaired deck only if wanted | PNG with alpha to match W12 | `scripts/river_crossing.gd` | LATER | Artist |
| Dark gap under the boulder | The three stones are IN THE GAME (28 December 2026). Still drawn in code: the gap under the boulder by the bank | PNG with alpha to match W12 | `scripts/river_crossing.gd` | LATER | Artist |
| Five memory plants | IN THE GAME (28 December 2026): in the woods, the cutting tray, the pressing stand, the five beds and the satchel. The puzzle tiles still have their own drawn symbols | five PNG with alpha | `scripts/living_garden.gd`, `memory_tray.gd`, `finale.gd` | LATER | Artist |
| Cutting tray, pressing stand, recess | A wooden tray of soil (Community Garden); a slanted stand with five sheets, empty and full; the gap behind the rose arch (W19) | PNG with alpha | `memory_tray.gd`, `living_garden.gd` | SOON | Artist |
| Five beds in the old garden | Outlined beds on the grass from (980, 668), empty and planted | PNG with alpha to match W20 | `scripts/finale.gd` | SOON | Artist |
| Lanterns | Paper or glass lanterns for the square, and the one Oliver carries | PNG with alpha, unlit and lit | `lantern_evening.gd`, `finale.gd` | SOON | Artist |
| The tall shape | A tall dark figure among the trunks, seen for a moment. Internal brief with the owner only | PNG with alpha | `scripts/ending_sequence.gd` | LATER | Artist |
| Cabinet for the cabin | The story's cabinet is the chest under the window in the interior picture. Paint a cabinet, or keep the chest and change the word | PNG over `hale_cabin_interior.webp` | `scripts/hale_cabin_interior.gd` | SOON | Artist / Owner |
| Frames on the mantel | Four small frames and one larger empty one; drawn in code round the real photographs | PNG with alpha | `scripts/hale_cabin_interior.gd` | LATER | Artist |
| Item icons | `cabinet_key`, `silas_notebook`, `lantern`, `fishing_rod`, `locket`, `child_drawing`, `specimen_list`, `soil_token`, `coco_slip` and the five `plant_*` use the generic icon | 384x384 PNG each | `data/items.json` | SOON | Artist |
| Locket, child's drawing, specimen list, Silas's last letter | Close-up pictures; today they are text (EV-CL-007, EV-CL-008) | PNG as `letter_unsent.png` | item viewer, journal | SOON | Artist |
| Small events (WP8) | A lantern's glow far up the trail (W06), and a bottle with a note at the water's edge by the dock (W13) | PNG with alpha to match the pictures | `scripts/ambient_events.gd` | LATER | Artist |
| Puzzle tiles | Clock marks, moon, wave, plants and the evidence tiles; drawn in code | PNG with alpha | `scripts/ui/puzzle_glyphs.gd` | LATER | Artist |
| Photograph details | PH-02: a figure in the cottage window, if wanted. PH-03: a date in the notebook, and the plant's roots curling in the trail mark. PH-04: three carved stones by the girl, an opening under the bank reflected in the water, and "moon, leaf, wave" in pencil on the back. PH-05: an old tree near the cabin, and the pencilled date on the back. The text tells the pencilled lines until then | repaint of the delivered pictures | `data/evidence.json` | LATER | Artist |
