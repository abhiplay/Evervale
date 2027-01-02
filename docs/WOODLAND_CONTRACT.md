# Woodland network contract (21 scenes, W01 to W21)

Source: `C:\Users\IT\.codex\.chatgpt-projects\g-p-6abcaafd9db48191b8066857befbad48\forest network\CLAUDE_NETWORK_BUILD.md` (read it: connections, blockers,
unlock conditions are binding) and its 21 PNGs (1672x941). Also `CLAUDE.md`, `docs/STORY_CANON.md`. This file is the contract between the parts.

## Architecture
* One generic scene script `scripts/woodland_scene.gd` (`extends "res://scripts/exterior_home.gd"`, no `class_name`) reads `data/woodland/<ID>.json` for its scene
  (the id comes from the scene's metadata `woodland_id`). 21 tiny scenes `scenes/woodland/<ID>.tscn` (script + metadata only; the picture is loaded by the script).
* Pictures are copied to `assets/environments/woodland/<ID>-<name>.png` (copy from the source folder; keep names; the engine part does the copying and `--import` is NOT
  run by agents: the integrator runs it once at the end).
* Movement is limited to the **walkable polygons** (the visible paths and clearings) from the JSON, not blind pixel solids: a step is allowed only when the target point
  is inside any walkable polygon (and not inside a blocker). Polygons are in picture pixels (1672x941), hand-authored by looking at the picture; they must follow the dirt
  path / clearing, keep a margin from trees, water, rocks and walls, and connect every exit mouth, spawn and interactable of the scene.
* Exit and spawn use the exterior_home conventions: Oliver's feet position is the player position; `spawn` names are scene-local.
* Y-sorting: scenery is flat background; characters are drawn above it. Props the author wants drawn in front of the player (low branches) are out of scope.

## `data/woodland/<ID>.json` schema
```
{ "id": "W05", "name": "Mossy Clearing",
  "picture": "res://assets/environments/woodland/W05-mossy-clearing.png",
  "default_spawn": "from_W04",
  "spawns": { "from_W04": [x, y], ... },                    // one `from_<Wnn>` for every neighbour in the adjacency list; also "from_village" for W01
  "walkable": [ [[x,y],[x,y],...], ... ],                   // polygons
  "exits": [ { "id": "W05_to_W06", "to": "W06", "spawn": "from_W05", "rect": [x,y,w,h],
               "requires": "flag_name",                     // optional: stays inactive until world_state[flag] is true
               "blocked_message": "text" } ],               // shown when pressed against a blocked exit
  "village_exit": { "rect": [x,y,w,h] },                    // W01 only: leaves to the world map (place `forest`)
  "blockers": [ { "id": "W02_W04_trunk", "exit": "W02_to_W04", "polygon": [[x,y],...], "requires": "flag_name", "message": "text" } ],
  "interactables": [ { "id": "...", "pos": [x,y], "label": "...", "lines": ["..."] } ]   // optional, small and honest (see below)
}
```
Rules: `rect`s sit exactly where the dirt path visibly reaches a picture edge (never in canopy, water, rocks, walls, thorns, a fallen tree). A blocked route's blocker polygon
is subtracted from walkable until its flag is set and its exit is inactive until then (the engine implements this from `requires`). Exits are **paired**: `Wxx_to_Wyy` in
one scene and `Wyy_to_Wxx` in the other; the destination `spawn` is `from_<source id>` and lies just inside the destination's matching path mouth (inside walkable, outside any exit rect, so
there is no immediate re-trigger).

## Blocked routes and flags (from the guide; blocks are only where the artwork blocks; both sides' exits carry `requires`)
| Route | Flag | Story/tool |
|---|---|---|
| W02 <-> W04 | `woodland_west_open` | the old saw (the woodland interactable "Cut the trunk" when the player has item `clearing_tool`, found in W03 during EV-MQ-005), or a game that is past EV-MQ-005 |
| W10 <-> W11 | `woodland_boulders_cleared` | item `miners_tool` |
| W05 <-> W15 | `woodland_passage_open` | `mission_complete:EV-MQ-008` equivalent flag `woodland_passage_open` set when EV-MQ-008 completes (until then it stays sealed) |
| W16 <-> W17 | `woodland_thorns_cleared` | item `machete` |
| W17 <-> W19 | `woodland_hidden_trail_open` | flag set when EV-MQ-010 starts or `ancient_tree_event_done` |
| W20 <-> W21 | `woodland_hollow_open` | flag set by EV-MQ-011 |
Tools (`clearing_tool`, `miners_tool`, `machete`) do not exist yet: the engine part adds them to `data/items.json` as plain items with placeholder icons (reuse an existing icon) AND a
debug/QA way to open each route (`Woodland.open_route(flag)` static helper that sets the flag). Unlocking by using the item at the blocker is an interactable on the blocked side ("Use the machete" etc.) which consumes nothing and sets the flag.
**The player must be able to reach W01..W05 (first two blocked: W02<->W04 is blocked, so W04 is reached from W03, W03 from W01) and the Hale Cabin W06 (via W05) from the start of the game; W06 must be reachable once EV-MQ-004 gives `cabin_lead_known`; before that W06 is open too (no gating), but nothing in it is required.**

## Interactables (small, honest placeholders)
Each scene: at most 2 to 4 short Oliver lines about what is visible (the art is the content). W06 Hale Cabin: door (locked: "The door is locked."), chimney/woodpile, rain barrel, garden bed; each a line and a flag `woodland_W06_<thing>_seen`. W21: "the Hollow mouth" interactable that says it will not open (no transition until `woodland_hollow_open`; then a transition to a placeholder scene is NOT built: leave a clearly-commented TODO and a message). No reveal text: never say Mara, the Witch, or state the Hollow as fact beyond the neutral sentences already in the game. Coco follows (coco_follower) like in Forest.

## Ownership
| Part | Owns |
|---|---|
| ENGINE | `scripts/woodland_scene.gd`, `scripts/woodland.gd` (static helpers: route flags, `open_route`, scene path lookup), `scenes/woodland/*.tscn` (21), `assets/environments/woodland/*.png` (copies), `data/items.json` (add the three tools only), `tests/woodland_engine_test.gd` |
| AUTHORS 1..4 | `data/woodland/<ID>.json` for their group only: 1 = W01 to W06, 2 = W07 to W12, 3 = W13 to W18, 4 = W19 to W21 |
| INTEGRATOR | map/forest hookup, `forest_flowers.gd`, `data/locations.json` forest scene path, network tests, docs |

## Rules
No `class_name`; no `--import` (except the integrator at the very end); don't edit files you don't own; keep existing tests green; look at each picture (Read the PNG) before authoring; walkable
polygons need real care: a player must be able to walk from each spawn to each exit and interactable of the scene without leaving the polygons.
