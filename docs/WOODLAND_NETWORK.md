# Woodland network (W01 to W21)

The Woodland is 21 separate full-screen scenes, one per picture in the guide
(`C:\Users\IT\.codex\.chatgpt-projects\g-p-6abcaafd9db48191b8066857befbad48\forest network\CLAUDE_NETWORK_BUILD.md`). The binding contract
between the parts is `docs/WOODLAND_CONTRACT.md`. This file says what exists now.

## What was built

* `scripts/woodland_scene.gd`: one generic scene script (extends `exterior_home.gd`), data driven. Movement and click-to-walk are limited
  to the walkable polygons of `data/woodland/<ID>.json`, minus active blockers. Exits are paired and guarded against re-trigger.
* `scripts/woodland.gd`: static helpers (scene paths, adjacency graph, route flags, `open_route`, `open_all_routes`, `close_route`, `is_open`, `has_tool`).
* `scenes/woodland/W01.tscn` to `W21.tscn`: tiny scenes (script plus `woodland_id` metadata).
* `assets/environments/woodland/`: the 21 pictures (1672x941).
* `data/woodland/W01.json` to `W21.json`: polygons, spawns, exits, blockers, interactables.
* Three tool items in `data/items.json`: `clearing_tool`, `miners_tool`, `machete` (placeholder icons).
* The world map place `forest` (`data/locations.json`) now opens `W01` at spawn `from_village`. W01's `village_exit` returns to the map.
  `scenes/Forest.tscn` and the cave entrance are untouched and still work and are tested, but nothing on the map leads to them any more.
* EV-MQ-002 wildflowers: `scripts/forest_flowers.gd` takes a per-scene patch list. `WOODLAND_PATCHES` puts the bluebells in W01, the meadow
  daisies in W02 and the wild lavender in W03 (same item ids and the same `garden_flowers` list as the Forest, so the quest is unchanged).
  The Forest still uses its own three patches. `data/destinations.json` `forest` hides the objective marker in W01 to W03.
* Tests: `tests/woodland_engine_test.gd` (engine against a fixture), `tests/woodland_network_test.gd` (the real 21 scenes),
  `tests/woodland_screenshot.gd` (windowed only).

## Scenes

| ID | Name | Neighbours | Blocked routes |
|---|---|---|---|
| W01 | Woodland Entrance | village (map), W02, W03 | none |
| W02 | Old Forest Road | W01, W04, W12 | W04: `woodland_west_open` |
| W03 | Western Trail | W01, W04 | none |
| W04 | Fallen Tree Crossing | W03, W05, W02 | W02: `woodland_west_open` (trunk blocker here) |
| W05 | Mossy Clearing | W04, W06, W07, (W15) | W15: `woodland_passage_open` (ring blocker here) |
| W06 | Hale Cabin | W05, W10 | none |
| W07 | Forgotten Well | W05, W08, W12 | none |
| W08 | Forest Fork | W07, W09, W12, W10 | none |
| W09 | Creekside Path | W08, W13 | none |
| W10 | Ancient Watchpoint | W06, W08, W11 | W11: `woodland_boulders_cleared` (boulder blocker here) |
| W11 | Deep Forest | W10 | W10: `woodland_boulders_cleared` |
| W12 | Riverside Crossing | W02, W07, W08, W13, W15 | none |
| W13 | Fisherman's Rest | W09, W12 | none |
| W14 | Abandoned Shelter | W15 | none |
| W15 | Old Stone Circle | W14, W12, W16, (W05) | W05: `woodland_passage_open` |
| W16 | Overgrown Passage | W15, W17, W18 | W17: `woodland_thorns_cleared` (thorn blocker here) |
| W17 | Ancient Tree Clearing | W16, W19 | W16: `woodland_thorns_cleared`; W19: `woodland_hidden_trail_open` (blocker here) |
| W18 | Root-covered Path | W16, W19 | none |
| W19 | Hidden Garden Entrance | W17, W18, W20 | W17: `woodland_hidden_trail_open` (blocker here) |
| W20 | Ancient Garden | W19, W21 | W21: `woodland_hollow_open` (blocker here) |
| W21 | The Hollow Entrance | W20 | W20: `woodland_hollow_open` |

W05 to W15 is a shortcut the guide lists only in its blocked-routes table. W15's end of it is the faint trail at the bottom of the circle.

## Flags and how each opens

| Flag | Opens | By the game | Tool |
|---|---|---|---|
| `woodland_west_open` | W02 <-> W04 | `EV-MQ-005` completed | `clearing_tool` (the old saw) at the W04 trunk |
| `woodland_boulders_cleared` | W10 <-> W11 | nothing yet | `miners_tool` at the W10 east trail |
| `woodland_deep_open` | W02-W12, W05-W07, W06-W10 (start range); also required by W05-W15 | nothing yet (P4+) | none |
| `woodland_passage_open` | W05 <-> W15 | EV-MQ-008 completed | none |
| `woodland_thorns_cleared` | W16 <-> W17 | nothing yet | `machete` at the W16 thorns |
| `woodland_hidden_trail_open` | W17 <-> W19 | `ancient_tree_event_done`, EV-MQ-010 done or active | none |
| `woodland_hollow_open` | W20 <-> W21 | EV-MQ-011 completed | none |

A tool is used, not consumed. Using it at the blocker sets the flag. Missions EV-MQ-008 to 011 do not exist in `data/missions.json`, so those
story conditions cannot happen yet. The three tools are not given by anything yet either.

## Start range

Owner decision: a new game is limited to the scenes W01 to W06; W07 to W21 stay closed until the story opens them. One flag does it:
`woodland_deep_open` (route flag in `Woodland.ROUTES`, constant `Woodland.DEEP_FLAG`). Nothing sets it yet: the later quests (P4 and after) set
`world_state["woodland_deep_open"] = true` (or call `Woodland.open_route("woodland_deep_open")`) when the story opens the deeper woods.

Boundary exits (every connection between {W01..W06} and the rest), all gated by `woodland_deep_open`, both directions:

| Exit | Closed-route presentation (blocker + look spot, art still needed) |
|---|---|
| `W02_to_W12` / `W12_to_W02` | W02: blocker `W02_W12_overgrowth` at about (1530, 325) and look spot `W02_east_road` at (1440, 340) |
| `W05_to_W07` / `W07_to_W05` | W05: blocker `W05_W07_overgrowth` at about (1535, 430) and look spot `W05_east_path` at (1430, 440) |
| `W06_to_W10` / `W10_to_W06` | W06: blocker `W06_W10_overgrowth` at about (1460, 135) and look spot `W06_north_trail` at (1430, 230) |
| `W05_to_W15` / `W15_to_W05` | already sealed by `woodland_passage_open` (ring blocker); now ALSO needs `woodland_deep_open` (`ROUTES.woodland_passage_open.also`) |

A route needs ALL its requirements: `Woodland.is_open(flag)` first checks the flag's `also` list. W07 to W21 are not reachable from a new game at all
(the old `Forest.tscn` / `CaveEntrance.tscn` have no exit into the Woodland and nothing on the map leads to them; `data/locations.json` `forest` opens W01).
The closed routes are visible: a blocker polygon subtracts the path before the mouth (pressing against it shows the message), and a look spot with a line
of text stands in front of it (its `lines_open` is shown once the flag is set). The blockers are invisible polygons over the existing pictures: each needs
real overgrowth art at the listed position later. The reverse exits (W07, W10, W12) have the flag and a message but no blocker, as nothing can reach them.
With the flag set, the earlier network holds: 18 scenes reachable from a new game (all but W11, W17, W21), 21 with every route flag.
QA: `Woodland.open_route("woodland_deep_open")`, `Woodland.open_all_routes()`, or the fixture `tests/fixtures/woodland_fixture.json` (exit `T01_to_T04`, blocker `T01_deep`).

## Opening routes for QA

* In a test or the debugger: `load("res://scripts/woodland.gd").open_route("woodland_thorns_cleared")`, or `.open_all_routes()`; `.close_route(flag)` shuts one again.
* Or set the flag in `SaveSystem.state.world_state` by hand, or give the tool: `SaveSystem.add_item("machete")` and walk to the blocker.
* A scene refreshes its blockers a few times a second, so a flag set while standing in it takes effect without leaving.
* Run with the environment variable `WOODLAND_DEBUG=1` to draw the walkable polygons (green), blockers (red), exits (blue) and the village exit (yellow).

## What the network test covers

`tests/woodland_network_test.gd` (headless): all 21 data files and scenes load; every edge of the guide has paired exits and spawns (spawn walkable,
outside every exit); a flood fill inside each scene reaches every spawn, exit and interactable (blockers off), and with blockers on only flagged exits are
cut off and each blocker really cuts off its own exit; the graph walk from W01; each flag opens exactly its route (both in the JSON graph and in the engine,
by standing on each exit with only that flag open); the three tool unlocks (reachable spot, no tool no change, tool opens, tool kept); W21 and the
W20-W21 route; the three quest flowers (reachable, pickable, `garden_flowers_done`); a real click-walk from the map spawn in W01 up the road into W02.

## Known issues and decisions for the owner

* **Start state (superseded by "Start range" above).** The guide blocks only six routes, so without the start-range gate Oliver could reach 18 of 21 scenes
  (everything except W11, W17 and W21), including W07 to W10, the river and the stone circle. The guide's "initially allow W01 to W05" is a suggestion and
  its art has no blockers on W02-W12, W05-W07 or W06-W10, so no extra locks were invented. If the start should be limited, a progression flag on
  those edges (with an art blocker or a story reason) is needed. The network test pins the current set.
* Several connections have no clean path mouth in the picture: W01-W03 (the exit sits at the branch heap, not at the picture edge), W05-W15 (stone ring and the faint bottom trail
  of W15), W19-W20 (the cobbled path vanishes into canopy), W12 (five neighbours on three mouths, so exits are small), W17-W19, W20-W21, W02-W04 and W10-W11 (the art shows the blocker
  on only one side). Blocked exits without an art blocker on one side are shut by their flag and show a message when pressed.
* Fixed during integration: W10 had no blocker (its tool prompt was only in W11, which cannot be reached while the route is shut). W10 now has the boulder blocker and the miner's-tool prompt;
  W11's unreachable blocker was removed. W15 had no way back to W05 (spawn `from_W05`, exit `W15_to_W05`, a short corridor at the bottom). The W16 thorn blocker was shrunk so that its tool prompt
  has walkable ground. W04's unused `unlock` key was removed.
* Polygons were authored by eye. One screenshot pass (W01, W06, W10) was looked at; the other 18 scenes are verified only by data checks, not seen with the overlay drawn.
* W21's mouth leads nowhere: when `woodland_hollow_open` is set it only says so (TODO in `woodland_scene.gd`; the cave interior scene does not exist).
* Facing direction is not kept across scenes; blocked-route messages are toasts.
* Click-to-walk to a point on an exit's edge strip may stop a few pixels short (arrival radius 6 px); walking with the keys, or clicking past the edge, works.
* The old `Forest.tscn` is no longer reachable from the map. Its tests still pass. `forest_test.gd` was changed to expect W01 for the map place.
