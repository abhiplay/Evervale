# Evervale headless test baseline

Recorded 2026-12-28 on branch `act1-checkpoint`, after phases P4 to P8 were built: commit `e803a3e` **plus the uncommitted work of WP3 to WP8**
(river, moving water, garden, finale, ending, walking in the woods, whole-game test, small events). It replaces the baseline of 2026-12-22 (commit `44c4fe7`,
95 tests), which is in the git history.

**Purpose.** A change is accepted when it adds **no new failing check line**: every test marked pass here still passes, every failing test prints no
`FAIL` line that is not listed below, and no test newly times out or crashes. A known failing line may disappear.

## How it was run

- Runner: Godot 4.7.2 stable, `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/<name>.gd`
- Every `tests/*_test.gd` (119 files), up to six at a time, **each with its own `APPDATA` folder** so that tests running together do not share a save file and
  the player's save is out of reach. The seconds below are therefore longer than for a test run alone.
- 150 s limit for each test; 420 s for `library_test` and `walk_speed_test`, which finish but need longer.
- Skipped, because they are not headless checks: `*_screenshot.gd`, `playtest_*.gd`, `tour_*.gd`, `play_bookstore.gd`, `replay_*.gd`, `bake_cave_modular.gd`,
  `export_scene_layout.gd`, `cafe_walk.gd`, `cave_floor_mask.gd`.
- "pass" means exit code 0 and no `FAIL` line.

## Summary

- 119 tests: **117 pass**, **1 fails**, **1 times out**.
- Both were failing before P4 to P8 were built. `library_test` and `walk_speed_test`, which the old baseline could not see to the end, pass.

## Known failing check lines (copied exactly)

### `woodland_network_test` (exit code 1)
```
  FAIL W04 picture is 1672x941
1 CHECK(S) FAILED
```
(An art defect in `W04-fallen-tree-crossing.png`.)

### `reading_corner_depth_test` (TIMEOUT at 150 s)

Mended on 30 December 2026: the test looked for a rug, chair, lamp and table of their own; the shop has one reading corner picture. It passes (10 checks). What follows is how it failed before.
Prints this error at its start and then hangs. The test is stale: the node it reads no longer exists.
```
SCRIPT ERROR: Invalid access to property or key 'z_index' on a base object of type 'null instance'.
   at: _initialize (res://tests/reading_corner_depth_test.gd:28)
```

## Error output from passing tests (not check failures; recorded so they are not mistaken for regressions)

The lines Godot prints about leaked RIDs and pages as it closes are left out.

| test | first error line |
|---|---|
| `act1_end_save_test` | `ERROR: Failed to open '.../no_such_folder/backup.json'.` (on purpose: the test makes the backup fail) |
| `cave_interior_art_test`, `start_screen_motion_test`, `start_screen_test`, `title_menu_test` | `ERROR: 2 resources still in use at exit (run with --verbose for details).` |
| `cave_modular_test`, `character_size_test` | `ERROR: 1 resources still in use at exit (run with --verbose for details).` |
| `discovery_popup_test` | `ERROR: Parameter "t" is null.` |
| `ending_test` | `ERROR: Lambda capture at index 0 was freed. Passed "null" instead.` (from the test's own frame watcher, not the game) |
| `river_crossing_test` | `ERROR: Condition "!is_inside_tree()" is true.` (the test closes the puzzle screen before its delayed focus; not seen in play) |

## Per-test results

| test | result | checks ok | seconds |
|---|---|---|---|
| `act1_end_save_test` | pass | 10 | 3 |
| `ambient_events_test` | pass | 68 | 25 |
| `area_link_test` | pass | 24 | 10 |
| `area_markers_test` | pass | 10 | 6 |
| `beach_lighthouse_test` | pass | 7 | 5 |
| `bedroom_empty_test` | pass | 14 | 5 |
| `behind_shelf_test` | pass | 1 | 7 |
| `bookstore_test` | pass | 7 | 5 |
| `cabin_flow_test` | pass | 44 | 6 |
| `cabin_interior_test` | pass | 122 | 12 |
| `cafe_test` | pass | 6 | 4 |
| `cave_interior_art_test` | pass | 331 | 10 |
| `cave_modular_test` | pass | 104 | 3 |
| `cave_water_test` | pass | 13 | 3 |
| `character_size_test` | pass | 2 | 4 |
| `click_walk_test` | pass | 14 | 16 |
| `coco_follower_test` | pass | 31 | 13 |
| `community_garden_test` | pass | 110 | 9 |
| `connection_board_test` | pass | 28 | 4 |
| `destination_marker_test` | pass | 16 | 4 |
| `dialogue_pages_test` | pass | 11 | 2 |
| `dialogue_stage_test` | pass | 21 | 6 |
| `dialogue_touch_test` | pass | 2 | 2 |
| `discovery_popup_test` | pass | 10 | 4 |
| `elder_people_test` | pass | 47 | 4 |
| `ending_test` | pass | 20 | 15 |
| `evelyn_walk_test` | pass | 18 | 2 |
| `evidence_test` | pass | 72 | 2 |
| `exterior_test` | pass | 3 | 52 |
| `favours_test` | pass | 28 | 4 |
| `figma_art_story_test` | pass | 121 | 3 |
| `figma_art_wood_test` | pass | 97 | 4 |
| `figma_walks_test` | pass | 28 | 2 |
| `finale_flow_test` | pass | 38 | 7 |
| `finale_test` | pass | 64 | 8 |
| `fix_henry_test` | pass | 13 | 3 |
| `floor_map_test` | pass | 30 | 3 |
| `florist_evelyn_test` | pass | 5 | 3 |
| `florist_test` | pass | 6 | 4 |
| `forest_test` | pass | 9 | 4 |
| `furniture_collision_test` | pass | 8 | 23 |
| `garden_cottage_test` | pass | 61 | 6 |
| `garden_flow_test` | pass | 32 | 6 |
| `garden_props_art_test` | pass | 48 | 5 |
| `garden_quest_flow_test` | pass | 39 | 17 |
| `garden_ui_art_test` | pass | 15 | 2 |
| `gate_test` | pass | 8 | 4 |
| `hale_cabin_test` | pass | 19 | 4 |
| `home_entry_test` | pass | 9 | 15 |
| `home_floor1_test` | pass | 5 | 4 |
| `home_pets_test` | pass | 21 | 10 |
| `house_inspection_test` | pass | 32 | 4 |
| `house_reach_test` | pass | 21 | 7 |
| `house_stairs_test` | pass | 6 | 6 |
| `hud_map_test` | pass | 3 | 4 |
| `hud_test` | pass | 33 | 5 |
| `inventory_test` | pass | 29 | 2 |
| `journal_test` | pass | 39 | 2 |
| `lantern_evening_test` | pass | 12 | 5 |
| `lawn_test` | pass | 3 | 6 |
| `library_test` | pass | 217 | 258 |
| `living_garden_test` | pass | 81 | 11 |
| `map_walk_test` | pass | 58 | 23 |
| `memory_tray_test` | pass | 30 | 6 |
| `mission_tracker_test` | pass | 42 | 6 |
| `name_flow_test` | pass | 84 | 9 |
| `name_mission_test` | pass | 54 | 2 |
| `new_art_import_test` | pass | 28 | 2 |
| `npc_art_test` | pass | 29 | 3 |
| `npc_collision_test` | pass | 6 | 4 |
| `npc_wander_test` | pass | 91 | 20 |
| `objective_places_test` | pass | 11 | 3 |
| `oliver_8dir_test` | pass | 316 | 6 |
| `oliver_walk_test` | pass | 34 | 3 |
| `opening_test` | pass | 13 | 14 |
| `opening_walk_test` | pass | 8 | 13 |
| `pause_menu_test` | pass | 309 | 4 |
| `people_test` | pass | 20 | 5 |
| `phase1_test` | pass | 7 | 4 |
| `photo_viewer_test` | pass | 151 | 10 |
| `portrait_test` | pass | 9 | 3 |
| `postgame_test` | pass | 28 | 19 |
| `puzzle_generic_test` | pass | 26 | 2 |
| `puzzle_test` | pass | 37 | 2 |
| `puzzle_tiles_test` | pass | 17 | 3 |
| `reading_corner_depth_test` | TIMEOUT | 0 | 151 |
| `reveal_rule_test` | pass | 36 | 4 |
| `river_crossing_test` | pass | 69 | 20 |
| `river_flow_test` | pass | 58 | 12 |
| `road_graph_test` | pass | 53 | 2 |
| `rumour_board_test` | pass | 32 | 6 |
| `save_migration_test` | pass | 17 | 2 |
| `settled_house_test` | pass | 16 | 10 |
| `shed_quest_flow_test` | pass | 27 | 12 |
| `shed_quest_test` | pass | 51 | 6 |
| `sleep_test` | pass | 38 | 24 |
| `spine_data_test` | pass | 158 | 3 |
| `stairs_test` | pass | 4 | 4 |
| `stairs_up_test` | pass | 6 | 5 |
| `start_screen_motion_test` | pass | 22 | 4 |
| `start_screen_test` | pass | 20 | 3 |
| `symbol_puzzle_test` | pass | 39 | 2 |
| `temple_interior_test` | pass | 3 | 24 |
| `temple_test` | pass | 9 | 33 |
| `title_menu_test` | pass | 155 | 4 |
| `town_enter_test` | pass | 6 | 6 |
| `town_entry_test` | pass | 2 | 2 |
| `town_test` | pass | 7 | 3 |
| `trail_flow_test` | pass | 70 | 8 |
| `trail_mission_test` | pass | 63 | 2 |
| `trail_signs_test` | pass | 74 | 8 |
| `walk_speed_test` | pass | 65 | 159 |
| `walk_test` | pass | 12 | 2 |
| `water_flow_test` | pass | 91 | 10 |
| `whole_game_test` | pass | 159 | 46 |
| `woodland_engine_test` | pass | 72 | 14 |
| `woodland_hooks_test` | pass | 18 | 5 |
| `woodland_lanes_test` | pass | 21 | 15 |
| `woodland_network_test` | FAIL | 4 | 15 |

A few tests print no `ok` lines of their own, so a low or zero count beside "pass" is not a fault.
