# Evervale — Technical Baseline

Verified against the project on 2026-12-28, after phases P4 to P8 were built (branch `act1-checkpoint`). When this and the running
project disagree, the project is right: report the difference and correct this file.

## Verified from the project

| Area | Current verified value |
|---|---|
| Godot version | 4.7 (`project.godot` features); developed and tested with 4.7.2 stable |
| Scripting language | GDScript. A few `.py` files in `scripts/` are authoring tools, not part of the game |
| Renderer | `gl_compatibility` (desktop and mobile); viewport 960x540, stretch mode `canvas_items`, nearest-neighbour default texture filter |
| Main scene | `res://scenes/StartScreen.tscn` |
| Autoloads | `GameData` (`scripts/game_data.gd`), `SaveSystem` (`scripts/save_system.gd`), `HudEvents` (`scripts/ui/hud_events.gd`), `Hud` (`scenes/ui/hud/MainHUD.tscn`) |
| Player scene and controller | No separate player scene. Each area script builds a `CharacterBody2D` with a collision at the feet and a `CharacterSprite`; `move_player()` in `scripts/exterior_home.gd` moves it with `move_and_slide()`. Click-to-walk is `scripts/click_walker.gd` (an A* grid) |
| Room scene convention | `scenes/<Name>.tscn` is a small scene with one script. Most areas extend `scripts/exterior_home.gd` and set its variables (picture, collision data, spawns, exits, occluders). The woods are 21 scenes on one script, `scripts/woodland_scene.gd`, each with `data/woodland/W01..W21.json`. `scripts/room.gd` drives the temple interior from `data/rooms/` |
| Story in a scene | Phase nodes: child scripts without `class_name`, loaded by path and made with `.new(scene)`, named in the woodland data's `"scripts"` list or added in one line of the scene's script. An action the scene does not know goes to the children's `act(action)` |
| Room transition system | `_go_to(scene, spawn)`: writes `pending_spawn` and saves, fades, then `change_scene_to_file`; the next scene places the player at `SPAWNS[pending_spawn]`. The world map uses `data/locations.json` |
| Collision approach | `StaticBody2D` shapes from `data/*_collision.json`, apart from the picture. In the woods there are walkable polygons instead (`is_walkable`), and blockers tied to route flags (`scripts/woodland.gd`) |
| Sorting / occlusion approach | Per scene: a `y_sort_enabled` group (`DEPTH_SORTED`), or `OCCLUDERS`, rectangles of the picture drawn over the player while the feet are above their foot |
| Input actions | `move_left/right/up/down` (WASD, arrows) and `interact` (E, Enter), added in code by each scene's `_setup_input()`, not in `project.godot`. Click or tap also walks and uses |
| Missions | `data/missions.json` read by `scripts/mission_tracker.gd`: steps end on conditions such as `flag:`, `item:`, `clue:`, `visited:` and `opened:` (`condition_met()` has them all). Flags are in `world_state` |
| Puzzles | `scripts/puzzle.gd` (state), `data/puzzles.json` (definitions), `scripts/ui/symbol_puzzle.gd` (the one screen) |
| Save/load implementation | One JSON file, `user://evervale_save.json`, `SAVE_VERSION` 3 with migrations. Scripts under `res://tests/` are switched to `user://evervale_test_save.json` |
| Automated tests | `tests/*_test.gd`, each a `SceneTree` script run headless; results and known failures in `docs/TEST_BASELINE.md`. `tests/whole_game_test.gd` plays EV-MQ-005 to the end |

Two things to know when writing tests: a `-s` script cannot `preload` a script that uses an autoload (load it after the first
frame), and `move_and_slide()` takes full steps only inside a physics frame (`await physics_frame` first).

## Godot 4 guidance (the project uses Godot 4.7)

- `CharacterBody2D` is generally appropriate for a script-controlled player with collision.
- `Area2D` is generally appropriate for proximity triggers, interaction zones, and transition zones.
- `CollisionShape2D` / `CollisionPolygon2D` should be used for explicit collision geometry.
- `Node2D.y_sort_enabled` can support Y-based draw ordering where the art perspective requires it.
- `AnimationPlayer` or `AnimatedSprite2D` may be appropriate depending on how existing animation assets
  and state logic are organized.
- `Resource`-based data definitions can be useful for reusable room, item, or dialogue data.
- `NavigationAgent2D` should only be introduced if actual pathfinding is required; it is not a
  substitute for a well-designed player collision and movement controller.

Do not apply Godot 4 APIs if the project is on Godot 3. Do not migrate versions as part of
ordinary feature work.

## Hybrid room implementation considerations

For each room, determine which elements are:
- baked into the background image;
- independent visual nodes;
- independently animated;
- interactive;
- solid to the player;
- foreground/occluding;
- triggers or navigation boundaries.

A large background image should not automatically become one giant collision shape. Build
collision from intended walkable boundaries and solid gameplay objects. Likewise, not every
visible furniture pixel needs collision.

## Performance and asset discipline

- Inspect source image dimensions, import settings, texture filtering, and compression before
  changing asset pipelines.
- Avoid loading duplicate copies of large room textures unnecessarily.
- Prefer reuse of shared resources where appropriate.
- Do not lower visual quality or alter project-wide rendering settings without profiling and
  a clear reason.

## People's size and the view (28 December 2026)

- Oliver is 88 pixels tall on a 960 x 540 screen in every scene he walks in (`PlayerCharacter.SCREEN_HEIGHT`). The town map's marker is not part of this.
- A scene sets `PLAYER_SCALE = PlayerCharacter.scale_for(n)`: how tall a person is in its painting, in picture pixels, judged by its doors and furniture. `FitCamera` then brings the view closer until that is 88 pixels, and follows him inside the picture's edges.
- A room painted close up uses `PlayerCharacter.WHOLE_PICTURE`: the whole picture stays on screen.
- Library rooms use `person_height` in `data/library.json`. Townspeople have a `height` against Oliver's in `data/people.json`. Pets and story figures follow `PLAYER_SCALE`.
- `tests/people_size_test.gd` checks every scene. A new scene needs only its `PLAYER_SCALE`.
