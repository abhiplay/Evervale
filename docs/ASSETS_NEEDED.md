# Assets still needed

**Reconciliation (2026-12-17):** this file is the current merged view as of today. `docs/Evervale_Asset_List_Still_Needed.xlsx` and `docs/Evervale_Asset_List_Garden_Quest.xlsx` are older detail lists; they were not regenerated from this file. Where they disagree, this file wins; check anything that appears only in the spreadsheets before dropping it.

Compiled 2026-12-17 from the repo (docs, data/*.json, data/woodland/*.json, assets/). Mirrored in the Figma file "Assessments", page Game,
section "11 Woodland Walk Map", panel "Assets still needed". When an item is delivered, strike it here first, then update Figma.

Priority: **NEXT** = blocks the next phase (P4 cabin hub and the woodland routes after the start range), **SOON** = needed within the current act,
**LATER** = polish. Owner: **Artist** or **Eng/Design** (a decision or code change, not art).

Sizes follow the existing assets: scene backgrounds 1672x941 (WebP or PNG), item icons 384x384 PNG with alpha, portraits as in `assets/portraits/<name>/`,
character sheets as in `assets/characters/npcs/`.

## Delivered recently (do NOT list as needed)


- Townsman and Townswoman walk sheets (Figma 399:11 and 400:32): 8 frames x 4 directions in `assets/characters/npcs/town_male_business_a_walk.png` and `town_female_shorts_walk.png`, plus one-frame idles. The Townswoman is now a purple cardigan and cream skirt (the id stays `townswoman_shorts`).
- Oliver walk and standing poses (owner sheets, 2026-12-22): eight directions x 8 frames of 300 x 667 in `assets/characters/oliver/walk_*` (from `docs/oliver_walk_sheet_reference.webp`), and one standing pose per direction in `assets/characters/oliver/idle/` (from `docs/oliver_turnaround_reference.webp`). The earlier realistic four-direction walk (Figma 401:36) is kept unwired in `assets/characters/oliver/alt_realistic_walk/`, and realistic standing poses (`docs/oliver_turnaround_reference_2.webp`) in `alt_realistic_idle/`. Still wanted: nothing for coverage; the walk sheet has a few uneven frames (south-west 1 and 2, north-east 3 to 5) and the standing poses are a little stockier than the walk, so a redraw pass would help if the owner wants it.
- Townsman neutral and gesture portraits, Townswoman neutral portrait, and the photograph placeholder replacement (above).
- Elder Ashby and Rose sprites and portraits (Figma import). They still have NO walk art (see Characters). Rose portraits are in `assets/portraits/rose/` (11 expressions); her idle frames are in `assets/characters/npcs/rose/` and `rose_idle.png`.
- Hale cabin exterior and interior art (`assets/cabin/*.webp`, stored only, not wired; see `docs/CABIN_ART_NOTES.md`).
- Noticeboard art (done).
- Story art from the Figma "Game" page (2026-12-18), stored under `assets/`: the five cabin photographs, front and back (`assets/items/photos/ph01..05_front/back.png`, cut-outs, about 390x350 native, smaller than the 1200x900 asked for); the eight Silas notebook pages (`assets/items/notebook/silas_page_1..8.png`, about 365x470); the unsent letter (`assets/items/letter_unsent.png`, 1109x1323); the Hale cabin top-down kit (`assets/cabin/kit/`, see `docs/CABIN_ART_NOTES.md`); and a mine/cave kit sheet (`assets/environments/kit_reference/`). Only the EV-PH-01 photo back is wired (`data/evidence.json`). The rest has no item, clue or scene slot yet (P4 is not built).
- Item icons: apple, honey jar, rope, stone (`assets/items/`). The items are not yet defined in `data/items.json` (a design decision, listed below).

## 1. Woodland scenes (art blockers for closed routes and missing pieces)

Closed routes are currently invisible polygons over the existing pictures (`data/woodland/<ID>.json`, `blockers`). Each needs real art placed over the picture.

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Overgrowth blocker, W02 east | Dense brush across the east road mouth, about (1530, 325). Look spot `W02_east_road` at (1440, 340) | PNG with alpha, about 260x220, drawn to match W02 lighting; add an "open" (cut back) state if it should animate | W02, blocker `W02_W12_overgrowth`, flag `woodland_deep_open` | NEXT | Artist |
| Overgrowth blocker, W05 east | Same family, at about (1535, 430). Look spot `W05_east_path` at (1430, 440) | PNG with alpha, about 260x220 | W05, blocker `W05_W07_overgrowth`, flag `woodland_deep_open` | NEXT | Artist |
| Overgrowth blocker, W06 north | Same family, at about (1460, 135). Look spot `W06_north_trail` at (1430, 230) | PNG with alpha, about 260x220 | W06, blocker `W06_W10_overgrowth`, flag `woodland_deep_open` | NEXT | Artist |
| Thorn wall, W17 to W19 route | Blocker for the hidden trail, W17 side (the W19 end shows it too) | PNG with alpha, sized to the W17 blocker polygon | W17 / W19, flag `woodland_hidden_trail_open` | SOON | Artist |
| Hollow-route barrier, W20 to W21 | Blocker for the route at W20 (the cave mouth side) | PNG with alpha, sized to the W20 blocker polygon | W20 / W21, flag `woodland_hollow_open` (EV-MQ-011) | LATER | Artist |
| Boulder pile art, W10 east trail | Boulders that the miner's tool clears; blocker `W10_boulder_pile` at about (1560-1672, 330-420). Needs a cleared state | PNG with alpha, two states (blocked, cleared) | W10, flag `woodland_boulders_cleared` | SOON | Artist |
| W12 bridge rail section | A rail/plank section for the old plank bridge (look spot `W12_bridge` at (840, 430)) if the bridge becomes a gate or set piece | PNG with alpha, to match W12 | W12 | LATER | Artist |
| W21 cave interior | The scene behind the W21 mouth. Today the mouth leads nowhere (TODO in `scripts/woodland_scene.gd`). `assets/environments/cave_interior.webp` exists from the old Forest and may be reusable, decide first | 1672x941 | W21, route flag `woodland_hollow_open` | LATER | Artist (after an Eng/Design decision) |
| Cleared-state art for existing tool blockers | W04 trunk (`clearing_tool`), W16 thorns (`machete`), W05/W15 ring: confirm each has a cleared picture or accept a fade-out | PNG with alpha | W04, W16, W05 | SOON | Artist |

## 2. Story and cabin

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Cabin photographs, five (front and back each) - **DELIVERED as art (Figma), not yet wired except the PH-01 back; larger/higher-resolution versions optional** | Evidence photos found in and around the cabin. New cut-outs are in `assets/items/photos/`. The Figma PH-01 front shows a different picture from `ph01_front.png` (no watering can), so `ph01_front.png` stays; decide which is canon. Backs: LEAF, FENCE, LENS, WAVE, HOLLOW in order, blank ruled lines. Only the PH-01 back is wired | each about 1200x900 PNG, plus a back | `data/evidence.json` (`placeholder: true` on EV-CL-004 and EV-PH-01); `docs/P1_CONTRACT.md` | NEXT (P4) | Artist |
| Silas's notebook images - **DELIVERED as art (Figma), stored only** | Eight pages in `assets/items/notebook/`. Pages 4, 5 and 8 print the Hollow Witch title, "I believe she survived" and "the Hollow Witch is Arthur's daughter" in the image text: they break the reveal rule, so do not show them before the reveal (gate them or repaint neutral text). Low resolution next to `journal_spread.png`. Pages the player can open in the item viewer | PNG pages, as `journal_spread.png` | cabin hub (P4), item viewer | NEXT (P4) | Artist |
| Unsent letter - **DELIVERED as art (Figma), stored only** | `assets/items/letter_unsent.png`; no item or clue (EV-CL-006) exists yet to point at it. Letter image for the item viewer. `letter_arthur.webp` is a different letter and stays | PNG or WebP, as the existing letter | cabin hub (P4) | NEXT (P4) | Artist |
| Clock art | Clock prop/close-up for the cabin | PNG with alpha, prop plus an optional close-up view | cabin hub (P4) | SOON | Artist |
| Cabin scene wiring art pass - **PARTLY DELIVERED (Figma kit, top-down, stored only)** | Delivered in `assets/cabin/kit/`: oak and ivy occluders, rope-crate hotspot states, four hotspot icons, a top-down cabin, ground tiles. Still missing for the existing three-quarter `hale_cabin_exterior.webp`: porch and table occluders, open-door and lit-lantern states. Foreground occluders (porch, ivy, table) so Oliver can pass behind them; hotspot art states (open door, lit lantern) | PNG layers over `hale_cabin_*.webp` | `docs/CABIN_ART_NOTES.md`, W06 | NEXT (P4) | Artist |
| Elder props | Props tied to Elder Ashby (for example a walking stick, a bench or a basket) | PNG with alpha | Elder Ashby scenes (EV-MQ-004 / P2) | SOON | Artist |
| Trail carved leaf | The carved leaf mark as scene art (today a glyph drawn in code) | PNG with alpha, to match W03/W05 bark | `docs/P3_CONTRACT.md`, `scripts/ui/symbol_puzzle.gd`, W03/W05 | SOON | Artist |
| Trail cache, closed and open | The hollow in the roots at the edge of W05, two states | PNG with alpha, two states | W05, `docs/P3_CONTRACT.md` | SOON | Artist |
| ~~Photograph placeholder replacement~~ - **DELIVERED (Figma), not wired** | New framed family photograph at `assets/items/photo_placeholder_new.png` (1113x988, transparent). Nothing loads `photo_placeholder.png` today (evidence.json only has a `placeholder: true` flag), so nothing was repointed; the old file stays. Owner to decide where it is used (it probably suits EV-PH-01 Hale family; `ph01_front.png` is untouched) | PNG | cabin photographs (above) | DONE | Artist |
| Symbol puzzle button art | Three button faces for the symbols: carved leaf, fence and lens. Today they are drawn in code | PNG with alpha, three buttons (optional pressed state) | `docs/P3_CONTRACT.md`, `scripts/ui/symbol_puzzle.gd` | SOON | Artist |
| Real partial cabin map image | Half a hand-drawn map, trail east through the clearing, rest torn. Currently reuses `letter_arthur.webp` | PNG, about 1200x900 | item `cabin_map_partial` | SOON | Artist |

## 3. Characters and portraits

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Hale family designs | Arthur, his wife, and their daughter as a child (the photograph) and as an adult: reference sheets, then sprites and portraits where they appear. Arthur and Evelyn portraits exist; the wife and the child do not | reference sheet plus portrait set | `data/characters.json`, EV-PH-01 | NEXT (P4) | Artist |
| Professor Silas Wren | Design is only a single portrait (`assets/portraits/Professor silas wren.png`). Needs a sprite sheet and an expression set if he appears in person | sprite sheet as `npcs/`, portrait set | `data/characters.json` | SOON | Artist |
| Villain/antagonist design brief (internal, owner only) | Design brief and reference sheet for the antagonist. Internal note only: nothing here is player facing. Reveal rule: never name Mara, never call the daughter the Witch, never state the Hollow or the Unremembered as fact | reference sheet | story arc, P4 onward | LATER | Artist (after a story decision) |
| Elder Ashby walk art | Walk cycle (four directions). Idle exists | sprite sheet as `npcs/*_walk.png` | Elder Ashby | SOON | Artist |
| Rose walk art | Walk cycle (four directions). Idle exists. An older `assets/characters/npcs/rose_walk.png` (679x364, dated before the Figma import, not referenced by any script) is still there; confirm whether it matches the new idle style, otherwise draw new walk art | sprite sheet | Rose | SOON | Artist |
| Rose licensed idle sheet | The earlier 28-frame licensed idle sheet was replaced by the Figma 19-frame import (`rose_idle.png` is now 1843x91, 19 frames; the earlier sheet is not in git). Regenerate it only if the licensed frames are still wanted (needs the owner's NPC rpgmvp files; the licensed exception in CLAUDE.md) | decrypted PNG, same pipeline as `assets/characters/npcs/` | Rose | LATER | Eng (owner supplies the rpgmvp) |
| Townsman portrait set - **PARTLY DELIVERED (Figma): neutral and gesture** | `assets/portraits/townsman/neutral.png` and `gesture.png` (384x497, from the two poses of Figma 399:7); `PORTRAITS` has the entry and every other emotion falls back to neutral. He is bearded (canon is the Figma image). Still missing: smile, happy, laughing, thinking, surprised, worried, sad, warm, wince | `assets/portraits/townsman/`, same expression set as `elder_ashby/` | `data/people.json` `townsman_business` | SOON | Artist |
| Townswoman portrait set - **PARTLY DELIVERED (Figma): neutral only** | `assets/portraits/townswoman/neutral.png` (384x497, bust from Figma 400:19); `PORTRAITS` has the entry and every other emotion falls back to neutral. The Figma sheet also has six small head expressions (calm smile, laughing, surprised, uncertain, thinking, content) that are too small to use at portrait size; bust-framed versions are still wanted: smile, happy, laughing, thinking, surprised, worried, sad, warm, gesture, wince | `assets/portraits/townswoman/` | `data/people.json` `townswoman_shorts` | SOON | Artist |
| Charlie the pet art | Idle sheet for Charlie, like Coco's. He is drawn as a placeholder colour shape today | sprite sheet as `npcs/`, like Coco's idle | `data/home_pets.json` (`charlie`) | SOON | Artist |
| Remaining cast without art | In `data/characters.json` with no sprite or portrait: George Miller, Nora Ellis, Margaret Whitmore, Thomas Reed, Walter Brooks, Eleanor Finch, Samuel Carter, Clara Westwood, Daniel Foster. Only the ones that appear on screen need art; confirm which | portrait set and a sprite sheet each (the licensed townsperson sprites may serve as the sprite) | `data/characters.json` | LATER | Artist / Eng-Design triage |

## 4. Items and icons

| Item | What | Size / format | Used in | Priority | Owner |
|---|---|---|---|---|---|
| Clearing tool icon | Placeholder `icon_inventory.png` | 384x384 PNG | `data/items.json` `clearing_tool` | SOON | Artist |
| Miner's tool icon | Placeholder | 384x384 PNG | `miners_tool` | SOON | Artist |
| Machete icon | Placeholder | 384x384 PNG | `machete` | LATER | Artist |
| Trail Cache Key icon | EV-IT-021, placeholder. A leaf, a fence and a lens are scratched on its bow | 384x384 PNG | `trail_cache_key` | SOON | Artist |
| Old seed packet icon | Placeholder (reuses `garden_daisy.png`) | 384x384 PNG | `seed_packet_old` | LATER | Artist |
| Item definitions: apple, honey jar, rope, stone | Icons are delivered; entries do not exist in `data/items.json`. Decide name, category, description and where each is found | none (design decision) | `data/items.json` | NEXT | Eng/Design |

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
| Item definitions for apple, honey jar, rope, stone | See Items | `data/items.json` | NEXT | Eng/Design |
| Cabin P4 scope | Decide whether W06 keeps its picture or swaps to `hale_cabin_exterior.webp` (polygons, spawns and interactables would need rework) | `docs/CABIN_ART_NOTES.md` | NEXT | Eng/Design |
| W21 mouth destination | Cave interior scene does not exist; decide reuse of `cave_interior.webp` or a new picture | `scripts/woodland_scene.gd` TODO | LATER | Eng/Design |
| Missions EV-MQ-006 to 011 missing | `data/missions.json` stops at EV-MQ-005 (EV-MQ-002 to 005 exist). EV-MQ-006 to 011 do not exist, so routes `woodland_passage_open`, `woodland_hidden_trail_open` and `woodland_hollow_open` cannot open from the story yet | `docs/WOODLAND_NETWORK.md` | NEXT | Eng/Design |
| Tool pick-ups | `clearing_tool`, `miners_tool`, `machete` are not given by anything yet | `data/items.json`, Woodland | SOON | Eng/Design |
| Walkable polygon review for W07 to W21 | 18 scenes were verified by data checks only, not with the overlay drawn | `data/woodland/` | SOON | Eng |
| Chapter titles | HUD chapter titles in `data/hud.json` are placeholders until the story's chapter names are given | `data/hud.json` | LATER | Owner / Eng-Design |
| Placeholder dialogue copy | Lines in `data/map_events.json`, `data/our_new_home.json` and `data/home_pets.json` are placeholders until the real words are written | those files | LATER | Owner / Eng-Design |
| Road lock order | The order in which the town roads unlock is a placeholder until story canon fixes it (`docs/DESIGN_DELTA.md` line 81, `data/road_locks.json`) | `data/road_locks.json` | LATER | Eng/Design |
| Texture imports | Run the Godot import after new art lands so `.import` files exist | project | with each delivery | Eng |
