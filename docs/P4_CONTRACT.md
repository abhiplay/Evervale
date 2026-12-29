# P4 contract: the Hale cabin (EV-MQ-006, 007, 008) and EV-PZ-002, EV-PZ-003

Written after the build, from the code and data. Sources: `docs/FULL_GAME_BUILD_PLAN.md` section 5, `docs/STORY_CANON.md`, `docs/P3_CONTRACT.md`. Work packages WP0 to WP2.

## Where it happens
W06 (the cabin door) and one new room, `scenes/HaleCabinInterior.tscn`. The door is an action, not an exit: W06 has no new exit, and `from_cabin` is its way back. The room leaves to W06 by its own exit.

| Place | id | Oliver stands at | What it does |
|---|---|---|---|
| Cabin door (W06) | `W06_door` | the data's own spot | unlocks with `trail_cache_key` (kept), then goes inside |
| Table | `cabin_table` | (760, 625) | the study; later Silas's notebook; the evidence board in EV-MQ-011 |
| Wall clock | `cabin_clock` | (728, 345) | EV-PZ-003, then the letter |
| Chest under the window | `cabin_chest` | (853, 365) | the story's "cabinet"; opens with `cabinet_key` |
| Mantel | `cabin_mantel` | (395, 390) | the photographs, EV-PZ-002, later the lantern |
| Window | (no hotspot) | within 120 px of (835, 360) | the reflection, by itself, once the photographs are taken |

## Missions
| Mission | Chapter | Steps (what ends each) | Gives |
|---|---|---|---|
| EV-MQ-006 The Cabin on the Map | 2 | `cabin_door_opened`; visit `hale_cabin_interior`; `cabin_study_seen`; `cabin_clock_seen`; `cabin_cabinet_seen`; `cabin_photos_taken`; `cabin_reflection_seen` | EV-PH-02..05, `cabin_hub_open` |
| EV-MQ-007 Five Moments | stays 2 | `puzzle_pz002_solved`; `cabinet_opened`; clue EV-CL-005 | `cabinet_key` (EV-IT-031), `silas_notebook` |
| EV-MQ-008 What Silas Hid | 3 | `opened:silas_notebook`; `puzzle_pz003_solved`; clue EV-CL-006 | `letter_unsent`, `woodland_deep_open`, `bridge_route_known`, `storm_date_known` |

Puzzles: EV-PZ-002 is ph01 to ph05 in order; EV-PZ-003 is h9, m15. The places can be used in any order; what each does follows the missions and flags, not the objective on show.

## Files
`scripts/hale_cabin.gd` (W06, through the data's `"scripts"` key), `scripts/hale_cabin_interior.gd`, `scenes/HaleCabinInterior.tscn`, `data/hale_cabin_interior_collision.json`, `data/woodland/W06.json`. A later phase adds a node through `PHASE_SCRIPTS`, and may borrow the table while its action starts with `board:`.

## Rules
No `class_name` (scripts are loaded by path), no new image files, `SAVE_VERSION` stays 3, everything in `world_state`, data in JSON. A one-off writes its flag together with what it gives and checks it first; anything an interrupted save lacks is given again on the next visit. Nothing is timed, missable or used up. All words are placeholders until the owner replaces them, and every line passes `tests/reveal_rule_test.gd`.

## As built
- The delivered interior picture shows a **chest** under the window and no cabinet, so the chest stands in for it. The label says "Cabinet".
- The picture shows the front wall from outside: Oliver arrives just inside it, and the door is drawn over him while he is behind it.
- Drawn in code: the clock face and hands, the four small frames and the framed shed photograph, the rings. The figure in the glass is text only.
- The window's reach takes in the clock's spot, so Amelia may speak as he arrives there.
- WP0 added what every later phase uses: the `"scripts"` key and action forwarding in `woodland_scene.gd`, and `alt_tail`, slot captions, `solved_text` in the puzzle screen. EV-MQ-008 opens `woodland_deep_open` and `woodland_passage_open`.
- **Tests:** `hale_cabin_test`, `cabin_interior_test`, `cabin_flow_test`, `puzzle_tiles_test`, `whole_game_test`.
- **Open:** the world map's "Hale Cabin" label sits on a domed mansion in the painting.
- **Unverified (manual):** how the clock, the frames and the rings look over the picture was seen in a window, not reviewed by the owner; the puzzles were solved by script there, not by hand.
