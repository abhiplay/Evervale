# P5 contract: Across the River (EV-MQ-009) and EV-PZ-004

Written after the build, from the code and data. Sources: `docs/FULL_GAME_BUILD_PLAN.md` section 6, `docs/STORY_CANON.md`. Work package WP3.

## Where it happens
W12 (the old plank bridge), with things to find in W07, W08 and W13. The bridge is broken only while the mission is on.

| Thing | id | Oliver stands at | Gives |
|---|---|---|---|
| Rope on the well, W07 | `W07_rope` | (530, 672) | `rope` |
| Flat stone, W08 | `W08_stone` | (966, 484) | `stone` |
| Fishing crate, W13 | `W13_crate` | (960, 440) | `fishing_rod` |
| Rowing boat, W13 | `W13_boat` | (1012, 612) | `miners_tool`; optional, and still there after the mission |
| The bridge, W12 | `W12_bridge` | either side of the gap | mended with the rod, **or** the rope and the stone |
| River stones, W12 | `W12_stones` | (848, 672) | EV-PZ-004 |
| Under the bank, W12 | `W12_cache` | (818, 788) | `locket`, `child_drawing`, `specimen_list`, clue EV-CL-007 |

## Mission (chapter 4)
Mend the old bridge (`creek_bridge_fixed`); cross it (`river_voice_heard`); read the river stones (`puzzle_pz004_solved`: moon, leaf, wave, as pencilled on the back of EV-PH-04); open the river cache (clue EV-CL-007). Pick-up flags: `river_rope_taken`, `river_stone_taken`, `river_rod_taken`, `river_tool_taken`; the cache's is `river_cache_opened`.

## Files
`scripts/river_crossing.gd`, attached by the `"scripts"` key of `data/woodland/W07.json`, `W08.json`, `W12.json`, `W13.json`.

## Rules
No `class_name` (scripts are loaded by path), no new image files, `SAVE_VERSION` stays 3, everything in `world_state`, data in JSON. A one-off writes its flag together with what it gives and checks it first; anything an interrupted save lacks is given again on the next visit. Nothing is timed, missable or used up. All words are placeholders until the owner replaces them, and every line passes `tests/reveal_rule_test.gd`.

## As built
- The gap's blocker (`W12_bridge_gap`) is made by the script and never written to `W12.json`, so before and after the mission W12 is the plain scene. A save made on the bridge puts Oliver at the edge of the gap.
- The gap, the loose planks and the stones are pieces of the scene's own picture drawn again (placeholder art).
- The stream under the gap moves like the rest of the water (see "Between the phases" in `docs/PHASES_GUIDE.md`).
- The voice across the water is shown only as "A familiar voice"; it is never explained here.
- **Tests:** `river_crossing_test`, `river_flow_test`, `whole_game_test` (the rope and stone way; the rod is in `river_crossing_test`).
- **Unverified (manual):** the look of the gap and the stones, and the feel of finding the rope and the stone, need a player's eye; the tests press E and choose tiles by script.
