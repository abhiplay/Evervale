# P6 contract: The Living Garden (EV-MQ-010) and EV-PZ-005

Written after the build, from the code and data. Sources: `docs/FULL_GAME_BUILD_PLAN.md` section 7, `docs/STORY_CANON.md`. Work package WP4.

## Where it happens
| Thing | id | Oliver stands at | Gives |
|---|---|---|---|
| Heart-shaped leaves, W09 | `W09_twinheart` | (505, 520) | `plant_twinheart` |
| Root by the old hearth, W14 | `W14_hearthroot` | (884, 580) | `plant_hearthroot` |
| Machete, W14 | `W14_machete` | (985, 735) | `machete`; optional, and still there after the mission |
| Pale lily in the circle, W15 | `W15_lanternlily` | (758, 428) | `plant_lanternlily` |
| Red veil-flowers, W17 | `W17_emberveil` | (764, 606) | `plant_emberveil` |
| Clear-petalled flower, W18 | `W18_clearwort` | (1164, 568) | `plant_clearwort` |
| Cutting tray, Community Garden | `cutting_tray` | (1138, 420) | the first plant still missing, once per use, no waiting |
| Old pressing stand, W19 | `W19_herbarium` | (968, 492) | EV-PZ-005 |
| Behind the rose arch, W19 | `W19_recess` | (1222, 428) | clue EV-CL-008 |

## Mission (chapter 5)
Find the five plants (`memory_plants_done`); arrange the herbarium (`puzzle_pz005_solved`: clearwort, twinheart, hearthroot, emberveil, lantern lily, the order in Arthur's list); search behind the arch (clue EV-CL-008, flag `garden_recess_opened`). While the mission is on or done `woodland_hidden_trail_open` is open (W17 to W19). Having a plant is what counts, however it came; the tray needs `specimen_list`.

## Files
`scripts/living_garden.gd` (the `"scripts"` key of W09, W14, W15, W17, W18, W19), `scripts/memory_tray.gd` (a child of the Community Garden).

## Rules
No `class_name` (scripts are loaded by path), no new image files, `SAVE_VERSION` stays 3, everything in `world_state`, data in JSON. A one-off writes its flag together with what it gives and checks it first; anything an interrupted save lacks is given again on the next visit. Nothing is timed, missable or used up. All words are placeholders until the owner replaces them, and every line passes `tests/reveal_rule_test.gd`.

## As built
- **Shared file:** `scripts/community_garden.gd` got the guarded `add_child` line the plan allows **and** three lines that pass unknown actions on to its children, as `woodland_scene.gd` does. Without them the tray could not be used.
- The plants, the tray, the stand and the recess are drawn in code (placeholder art).
- W16 to W17 needs the machete, but W18 leads to W19 without it, so nothing in the mission depends on a tool.
- **Tests:** `living_garden_test`, `memory_tray_test`, `garden_flow_test`, `whole_game_test` (three plants from the woods, two from the tray).
- **Unverified (manual):** the look of the plants, the tray and the stand; the walk between the woods and the Community Garden over the town map (the tests enter each place directly).
