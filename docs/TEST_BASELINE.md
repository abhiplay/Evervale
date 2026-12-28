# Evervale headless test baseline

Recorded 2026-12-22 on branch `act1-checkpoint`, commit `44c4fe7` ("Act I checkpoint before building P4-P8"), working tree
clean apart from the untracked `scripts/_tmp_insp.gd` and the plan revision in `docs/FULL_GAME_BUILD_PLAN.md`.

**Purpose.** This is the reference for `docs/FULL_GAME_BUILD_PLAN.md` section 0.2. A build package is accepted when it adds
**no new failing check line**: every test marked pass here still passes, every failing test prints no `FAIL` line that is not
listed below, and no test newly times out or crashes. A known failing line may disappear.

## How it was run

- Runner: `C:\Users\IT\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/<name>.gd`
- One Godot process at a time, each test with a 150 s timeout (on timeout the runner stopped only the processes it started).
- Included: every `tests/*_test.gd` (95 files).
- Skipped (not headless checks, by their headers): `*_screenshot.gd`, `playtest_*.gd`, `tour_*.gd`, `play_bookstore.gd`,
  `replay_garden.gd`/`replay_lib.gd`, `bake_cave_modular.gd` (authoring tool), `export_scene_layout.gd` (dump tool),
  `cafe_walk.gd` (walk logger), `cave_floor_mask.gd` (helper class used by `cave_interior_art_test`).
- "pass" means exit code 0 and the test's own success line. Most print `ALL CHECKS PASSED`; these print another success line
  and were checked by hand: `coco_follower_test` and `figma_art_story_test` ("ALL PASSED"), `garden_ui_art_test`,
  `journal_test`, `pause_menu_test` and `rumour_board_test` ("0 failure(s)"), `new_art_import_test`, `puzzle_test` and
  `symbol_puzzle_test` ("PASS").
- The run wrote no project file (`git status` afterwards showed only the plan revision, this file and `scripts/_tmp_insp.gd`).

## Summary

- 95 tests: **91 pass**, **1 fails**, **3 time out** at 150 s.
- Failing: `woodland_network_test` (one check line).
- Timing out: `library_test`, `walk_speed_test` (both still printing `ok` lines when stopped, no `FAIL` line seen) and
  `reading_corner_depth_test` (a script error at its start, then it hangs).

**Limit of this baseline for the three timeouts.** Only the lines printed inside the 150 s window can be compared.
A `FAIL` line that would come after `library_test`'s 184th or `walk_speed_test`'s 55th `ok` line cannot be seen with
this timeout. A change that touches those areas needs a longer, separate run to be checked.

## Known failing check lines (copied exactly)

### `woodland_network_test` (exit code 1)
```
  FAIL W04 picture is 1672x941
1 CHECK(S) FAILED
```
(An art defect in `W04-fallen-tree-crossing.png`, noted before this baseline.)

### `library_test` (TIMEOUT at 150 s)
No `FAIL` line printed before the timeout. 184 `ok` lines; the last was
`  ok   library_main_hall: walking from from_right_wing, she goes through the door to LibraryBalcony`.
It never reaches its summary line within 150 s.

### `walk_speed_test` (TIMEOUT at 150 s)
No `FAIL` line printed before the timeout. 55 `ok` lines; the last was `  ok   the map constant is still 180`
(section "World map walker"). It never reaches its summary line within 150 s.

### `reading_corner_depth_test` (TIMEOUT at 150 s)
Printed only its first section heading (`The rug is floor, the furniture is sorted`), then this error on stderr, then hung:
```
SCRIPT ERROR: Invalid access to property or key 'z_index' on a base object of type 'null instance'.
   at: _initialize (res://tests/reading_corner_depth_test.gd:28)
```
(The test is stale: the node it reads no longer exists.)

## Error output from passing tests (not check failures; recorded so they are not mistaken for regressions)

| test | first stderr error line |
|---|---|
| `garden_cottage_test` | `SCRIPT ERROR: Cannot call method 'get_process_delta_time' on a previously freed instance.` (`scripts/scene_walkers.gd:42`) |
| `discovery_popup_test` | `ERROR: Parameter "t" is null.` |
| `cave_interior_art_test`, `start_screen_motion_test`, `title_menu_test` | `ERROR: 2 resources still in use at exit (run with --verbose for details).` |
| `cave_modular_test`, `character_size_test` | `ERROR: 1 resources still in use at exit (run with --verbose for details).` |

## Per-test results

| test | result | seconds |
|---|---|---|
| `area_link_test` | pass | 4 |
| `area_markers_test` | pass | 2 |
| `beach_lighthouse_test` | pass | 3 |
| `bedroom_empty_test` | pass | 2 |
| `behind_shelf_test` | pass | 5 |
| `bookstore_test` | pass | 2 |
| `cafe_test` | pass | 2 |
| `cave_interior_art_test` | pass | 5 |
| `cave_modular_test` | pass | 2 |
| `cave_water_test` | pass | 1 |
| `character_size_test` | pass | 2 |
| `click_walk_test` | pass | 14 |
| `coco_follower_test` | pass | 11 |
| `community_garden_test` | pass | 6 |
| `destination_marker_test` | pass | 2 |
| `dialogue_pages_test` | pass | 1 |
| `dialogue_stage_test` | pass | 3 |
| `dialogue_touch_test` | pass | 1 |
| `discovery_popup_test` | pass | 3 |
| `elder_people_test` | pass | 3 |
| `evelyn_walk_test` | pass | 1 |
| `evidence_test` | pass | 1 |
| `exterior_test` | pass | 50 |
| `favours_test` | pass | 3 |
| `figma_art_story_test` | pass | 2 |
| `figma_art_wood_test` | pass | 3 |
| `figma_walks_test` | pass | 1 |
| `fix_henry_test` | pass | 2 |
| `floor_map_test` | pass | 1 |
| `florist_evelyn_test` | pass | 1 |
| `florist_test` | pass | 2 |
| `forest_test` | pass | 2 |
| `furniture_collision_test` | pass | 22 |
| `garden_cottage_test` | pass | 4 |
| `garden_props_art_test` | pass | 4 |
| `garden_quest_flow_test` | pass | 14 |
| `garden_ui_art_test` | pass | 1 |
| `gate_test` | pass | 2 |
| `home_entry_test` | pass | 13 |
| `home_floor1_test` | pass | 3 |
| `home_pets_test` | pass | 7 |
| `house_inspection_test` | pass | 2 |
| `house_reach_test` | pass | 3 |
| `house_stairs_test` | pass | 4 |
| `hud_map_test` | pass | 2 |
| `hud_test` | pass | 4 |
| `inventory_test` | pass | 1 |
| `journal_test` | pass | 1 |
| `lawn_test` | pass | 5 |
| `library_test` | TIMEOUT | 150 |
| `map_walk_test` | pass | 17 |
| `mission_tracker_test` | pass | 3 |
| `name_flow_test` | pass | 6 |
| `name_mission_test` | pass | 1 |
| `new_art_import_test` | pass | 1 |
| `npc_art_test` | pass | 1 |
| `npc_collision_test` | pass | 3 |
| `npc_wander_test` | pass | 9 |
| `objective_places_test` | pass | 1 |
| `oliver_8dir_test` | pass | 3 |
| `oliver_walk_test` | pass | 1 |
| `opening_test` | pass | 11 |
| `opening_walk_test` | pass | 10 |
| `pause_menu_test` | pass | 2 |
| `people_test` | pass | 2 |
| `phase1_test` | pass | 2 |
| `photo_viewer_test` | pass | 9 |
| `portrait_test` | pass | 2 |
| `puzzle_test` | pass | 1 |
| `reading_corner_depth_test` | TIMEOUT | 150 |
| `road_graph_test` | pass | 1 |
| `rumour_board_test` | pass | 3 |
| `save_migration_test` | pass | 1 |
| `settled_house_test` | pass | 6 |
| `shed_quest_flow_test` | pass | 7 |
| `shed_quest_test` | pass | 3 |
| `sleep_test` | pass | 21 |
| `stairs_test` | pass | 2 |
| `stairs_up_test` | pass | 2 |
| `start_screen_motion_test` | pass | 3 |
| `start_screen_test` | pass | 1 |
| `symbol_puzzle_test` | pass | 1 |
| `temple_interior_test` | pass | 22 |
| `temple_test` | pass | 31 |
| `title_menu_test` | pass | 3 |
| `town_enter_test` | pass | 5 |
| `town_entry_test` | pass | 2 |
| `town_test` | pass | 2 |
| `trail_flow_test` | pass | 6 |
| `trail_mission_test` | pass | 1 |
| `trail_signs_test` | pass | 6 |
| `walk_speed_test` | TIMEOUT | 150 |
| `walk_test` | pass | 1 |
| `woodland_engine_test` | pass | 11 |
| `woodland_network_test` | FAIL | 10 |

## Tests the plan expects to change (owned updates, plan section 0.3)

These pass today and are expected to be edited by WP1 in the same change that would otherwise break them:
`trail_mission_test.gd:101`, `trail_flow_test.gd:140`, `figma_art_story_test.gd:73`. After that edit they must pass again.
