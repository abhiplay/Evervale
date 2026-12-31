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
| Autoloads | `GameData` (`scripts/game_data.gd`), `SaveSystem` (`scripts/save_system.gd`), `HudEvents` (`scripts/ui/hud_events.gd`), `Music` (`scripts/music.gd`), `MenuSounds` (`scripts/ui/menu_sounds.gd`), `SceneSounds` (`scripts/scene_sounds.gd`), `Hud` (`scenes/ui/hud/MainHUD.tscn`) |
| Player scene and controller | No separate player scene. Each area script builds a `CharacterBody2D` with a collision at the feet and a `CharacterSprite`; `move_player()` in `scripts/exterior_home.gd` moves it with `move_and_slide()`. Click-to-walk is `scripts/click_walker.gd` (an A* grid) |
| Room scene convention | `scenes/<Name>.tscn` is a small scene with one script. Most areas extend `scripts/exterior_home.gd` and set its variables (picture, collision data, spawns, exits, occluders). The woods are 21 scenes on one script, `scripts/woodland_scene.gd`, each with `data/woodland/W01..W21.json`. `scripts/room.gd` drives the temple interior from `data/rooms/` |
| Story in a scene | Phase nodes: child scripts without `class_name`, loaded by path and made with `.new(scene)`, named in the woodland data's `"scripts"` list or added in one line of the scene's script. An action the scene does not know goes to the children's `act(action)` |
| Room transition system | `_go_to(scene, spawn)`: writes `pending_spawn` and saves, fades, then `change_scene_to_file`; the next scene places the player at `SPAWNS[pending_spawn]`. The world map uses `data/locations.json` |
| Collision approach | `StaticBody2D` shapes from `data/*_collision.json`, apart from the picture. In the woods there are walkable polygons instead (`is_walkable`), and blockers tied to route flags (`scripts/woodland.gd`) |
| Sorting / occlusion approach | Per scene: a `y_sort_enabled` group (`DEPTH_SORTED`), or `OCCLUDERS`, rectangles of the picture drawn over the player while the feet are above their foot. Trees, rocks, pillars and furniture in the pictures are cut-out layers in that group (see "Things he can stand behind") |
| Input actions | `move_left/right/up/down` (WASD, arrows) and `interact` (E, Enter), added in code by each scene's `_setup_input()`, not in `project.godot`. Click or tap also walks and uses |
| Missions | `data/missions.json` read by `scripts/mission_tracker.gd`: steps end on conditions such as `flag:`, `item:`, `clue:`, `visited:` and `opened:` (`condition_met()` has them all). Flags are in `world_state` |
| Puzzles | `scripts/puzzle.gd` (state), `data/puzzles.json` (definitions), `scripts/ui/symbol_puzzle.gd` (the one screen) |
| Save/load implementation | One JSON file, `user://evervale_save.json`, `SAVE_VERSION` 3 with migrations. The game writes it as the player goes along ("Autosave"; Continue opens it). The player also has four slots of their own (`evervale_save_slot1.json` to `slot4`, `SaveSystem.save_slot`/`load_slot`), which are written only from the Save Game page. Scripts under `res://tests/` are switched to `user://evervale_test_save.json` |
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

## Things he can stand behind (29 December 2026)

- `data/scene_layers.json` lists, for each scene picture, the trees, rocks, pillars, lamps and furniture that stand in front of Oliver: an outline in picture pixels, and `base`, the height of its foot. Whoever stands higher up the picture than that is drawn behind it.
- `tools/cut_layers.gd` cuts them out of the scene's own picture into `assets/environments/layers/<scene>/`. `scripts/scene_layers.gd` puts them into the scene's sorted group; `exterior_home.gd` calls it for every scene, and `home_floor1.gd` again when the house is furnished (`HomeFloor1_settled`).
- `leaves` takes out the ground between leaves by colour; `bars` keeps only the dark bars of a gate or slatted roof; `slices` sorts a slanting thing in upright strips; `solid` and `solids` close ground he should not walk on.
- A thing that stands at an angle and that he can walk round (cart, bench, boat, shop stand) must not be sorted by its lowest corner, or it covers him when he is beside it. Give it `sort`: the back edge of where it stands on the ground (points from left to right; in `TALL` also a single number). `tests/in_front_test.gd` keeps spots beside and behind such things.
- After changing a scene's picture or walkable ground: run `tools/reach_map.gd`, then `tools/cut_layers.gd`, then import. The first lines of each tool say how.
- The coast scenes also keep their older `TALL` list. The temple interior has no layers: its solids already keep him clear of the furniture.
- `tests/scene_layers_test.gd` checks the cut-outs, their sorting, and that every spawn, exit and thing to use can still be reached.

## Library rooms

- Eight rooms in `data/library.json`, one scene each. Lounge, Study and Archive were added on 30 December 2026: the lounge opens from the main hall (west) and from reception, the study from the lounge, the archive from the door under the balcony.
- Floor: change `mask_shapes`, then `tools/library_masks.gd -- <room ids>` and import. All eight pictures are 1600x900. The tool does not draw the right wing's open mask (`mask_open_shapes` to `library_right_wing_open.png`): redraw it when that room's floor changes.
- The Map button opens the floor plan indoors and the pause menu's map elsewhere; the Settings button opens the pause menu's settings.

## Amelia at home, and the evening (30 December 2026)

- With Oliver only while a shared mission is on (EV-MQ-005 to 011: forest, trail, cabin, old garden), at the tray in the community garden, and on lantern evening: `scripts/amelia_companion.gd`, `together()`. She still appears wherever she speaks.
- Before they have settled in (from the end of the opening to CS-003) she looks round the house by herself: `scripts/amelia_explores.gd`, spots in `data/amelia_explores.json`. She comes to Oliver only for a place of `data/home_events.json` that has a `reply`. Test: `tests/amelia_explores_test.gd`.
- Otherwise she is at home with one chore or hobby per visit: `scripts/amelia_at_home.gd`, places and lines in `data/amelia_home.json`. Save keys in `world_state`: `amelia_home_now`, `amelia_home_away`.
- Night (`scripts/evening.gd`, `is_night()`) covers every scene and the world map while the objective is to sleep: Get some rest (EV-MQ-002) and Come back in the morning (S02). She is then upstairs in her night dress. Sleeping shows the two of them in bed and brings the day back.

## Music (29 December 2026)

- `scripts/music.gd` is an autoload that watches which scene is on and plays its piece from `data/music.json`; no scene calls it. A new scene needs one line there. `night` gives a piece for a scene that has its `NightTint`.
- The pieces are original: the notes and instruments are in `tools/compose_music.mjs` (Node), packed into `assets/audio/music/*.res` by `tools/pack_music.gd`. The commands are at the top of each.
- `default_bus_layout.tres` has the volumes `Music` and `Sound` under `Master`; the settings pages show a slider for each by themselves. New sounds go on `Sound`.
- `tests/music_test.gd` checks the loops, the cross-fades and that no scene is forgotten.
- A new game has its own sound (`assets/audio/begin.wav`, composed in `tools/compose_begin.mjs`): `Music.begin_story()` plays it while `scripts/ui/story_curtain.gd` takes the title to black and shows the first scene on its chord (`REVEAL`, 3.2 s, is in both files). `tests/new_game_sound_test.gd` checks it.
- **The opening film (a trial).** After Begin, `story_curtain.gd` opens on `scripts/cutscenes/opening_film.gd`: four painted shots (the town from the hill, the road, their faces, the house), 28 seconds, without words, each made of layers with a camera that moves between them. The front yard stands paused behind it and starts when the film melts away; Esc or Skip ends it. To take the film out, set `FILM` to `""` in `story_curtain.gd` (the first scene then appears on the chord as before). Layers are cut with `tools/cut_film.gd`, the car hums from `tools/compose_engine.mjs`. `SceneWalkers.walk_together` stands still while the game is paused. `tests/opening_film_test.gd`
- Sounds of places: the autoload `SceneSounds` (`scripts/scene_sounds.gd`) reads `data/scene_sounds.json`: loops, calls now and then, the ground for his steps, doors and shop bells, pets, and save flags that have a sound. No scene calls it; a new scene needs its lines there. Sources: `docs/SOUND_SOURCES.md`. Test: `tests/scene_sounds_test.gd`.
- Menu sounds: the autoload `MenuSounds` (`scripts/ui/menu_sounds.gd`) finds every button and slider by itself and hears screens open and close through `HudEvents.screen_open`; anything else asks with `HudEvents.menu_sound`. The sounds are made by `tools/make_sounds.mjs`, except `pickup`: a download from Pixabay (`object pick up.mp3`, 30 December 2026, Pixabay Content License), trimmed. It is heard whenever `SaveSystem.add_item` runs, but not in the first half second of a scene, when saves are put right. Test: `tests/menu_sounds_test.gd`.
- The Esc menu's first page: an objective step's `picture` (`data/missions.json`) names its photograph in `assets/ui/objectives/`, taken in the game by `tools/shoot_objectives.gd` (run it again when a scene's art changes). The page also shows the step's description and its place. A new step needs a `picture`. Test: `tests/objective_page_test.gd`.
- Talk has two looks (`scripts/scene_dialogue.gd`). Full screen: another person speaks, a pet is talked to, or the scene calls `conversation(parts)` (somebody answers Oliver) or `story_moment()` first. Otherwise a line by Oliver or by a thing is a small caption at the foot of the screen. Test: `tests/dialogue_stage_test.gd`.
- Behind a full-screen talk stands an eye-level painting of the place (`assets/environments/backdrops/`), named in `data/dialogue_backdrops.json` by scene, optionally by `zone` (the kitchen) and `after` or `before` (a cutscene: the empty house until CS-003, the furnished one from then on). A scene without one shows its own picture close up, and so do talks with a pet. Test: `tests/dialogue_stage_test.gd`.
- Watering: `assets/audio/garden/pour.wav`, made by `tools/make_sounds.mjs`, played by `scripts/garden_quest.gd` on the `Sound` bus.
- The noticeboard: `SceneDialogue.read_board()` shows `scripts/ui/noticeboard_view.gd` with the notices of `data/rumours.json` (`everyday`, or the rumours during EV-MQ-004) on `assets/ui/noticeboard/*.webp`. The originals are in `docs/art_requests/noticeboard/` (drawn with ChatGPT from the board's own picture). Test: `tests/rumour_board_test.gd`.
- Keeping to the ground: `tests/no_climbing_test.gd`. The Town Square doors are solid (`Solid_*_door`) just behind their exit strips, and each strip is as wide as its doorway.
- Side quests (`data/missions.json`, category "side"): `MissionTracker.can_begin_side`, `begin_side`, `active_side`, `side_step`. Begun ones are listed in `world_state.side_begun`; they never change the story's objective. The missions page and the map's "!" show them. A side quest without `completion_conditions` is a stub and cannot be begun. Built so far: S04 Charlie's Discovery (`scripts/charlie_quest.gd`, `tests/charlie_quest_test.gd`).
- S01, S02, S03, S05, S06, S08 to S13 and Walter's words in S07 are told step by step in `data/side_quests.json` and played by `scripts/side_quests.gd`, which `exterior_home.gd` adds to every walkable scene. A step belongs to a place (`pos`) or a person or pet (`who`) and names its flag, what it gives and takes, and its lines; a prop is drawn while its `if` holds (conditions of `ScenePeople`, plus `on:<quest>` and `later:<key>` for a night having passed). An open step puts `side` on the interactable, which E answers before its own lines; words the story still has for that person, and the small kindnesses for Coco, come first. `tests/side_quests_test.gd` plays them all (add `-- S01` for one). `tools/make_postcards.gd` makes the postcards from the game scenes.
- `data/side_quests.json` also has "looks": other words for a thing the scene already has, while conditions hold (the Town Hall noticeboard in S08 One Ladder, which reads differently before, during, on the day after the ladder is lent and from the next day on).
- S09 to S13 use more of `scripts/side_quests.gd`: `puzzle` (an id of `data/puzzles.json`; its `pictures` are drawn on the tiles by `scripts/ui/symbol_puzzle.gd`), `screen` (`scripts/ui/star_drawing.gd`, the stars of S12), `seat` (a picture of people sitting in place of Oliver and Amelia), `refresh_at` (the line of the talk at which the scene changes), props with `glows`, `solid`, `flat`, `z`, `tint` or `leave` (the heron flies off), and the list `nights` (where it is night, read by `scripts/evening.gd`). `later:<key>` is now a condition of `ScenePeople` as well, and a person may have `hide_if_any`: at the gathering of S13 the villagers are at the Town Hall and not at their own places. Places beside other places are in `data/destinations.json` (`via`: the way from a neighbouring scene). `tests/side_quests_test.gd -- S13` plays one of them. `tools/draw_quest_papers.gd` draws the star drawing and Nora's notes.
- Arrows on the floor (`scripts/exit_arrows.gd`, added by `exterior_home.gd` and `room.gd`): one in front of every way in and out of a scene, made from its `EXITS`, `GATE_RECT` and door, so a new exit gets its arrow by itself. A shut way has none until its flag is set. A door opened by an action (the cabin, the cave mouth) is listed in `ACTION_DOORS`; `PLACED` moves an arrow that lands badly. The world map has none. `tests/exit_arrows_test.gd` checks every scene.
- Section maps: the Map button opens the map of the part of town Oliver is in (`data/section_maps.json`, `scripts/section_map.gd`, `scripts/ui/floor_map.gd`; the pause menu's Area Map draws the same, and the mini map at the top right, `scripts/ui/mini_map.gd`, draws the part round him and opens it with a click). The mini map fades and lets clicks through while Oliver is near it (`NEAR`). Doors are green or red by the same flags the scenes' exits use, and `tests/section_map_test.gd` compares the two, so a new scene or exit must be added to the data. In sections with `discover`, places not found yet have no name and secret ones are not drawn. The rooms' pictures come from `tools/section_map_pictures.gd`; run it again when a scene's picture changes. `data/floor_plans.json` now only says which scenes are indoors.
- Personal space: people who stand in a scene, and Amelia at home, have `CharacterSprite.standing_collider` (three times the feet), so the player stops about a third of his height beside them. He himself keeps `feet_collider`, to fit between furniture. Keep the space smaller than a scene's `INTERACT_RADIUS`, or nobody can be spoken to.
- Small talk: `chatter` in `data/people.json` is a list of pieces (a list of lines, or `{if, lines}`), one said by chance each time and never the same twice running; words the story has (`lines_when`) come first. Guests, readers, the browser and the customer speak in the small caption (`REMARKS` in `scripts/scene_dialogue.gd`). Test for both: `tests/small_talk_test.gd`.
- The Emporium (`scripts/emporium.gd`) is an indoor scene on `coast_scene.gd`: a walkable outline and cut-outs of its own picture, not furniture nodes like the older shops. Its `INTERACT_RADIUS` is 100 so that George is spoken to across the counter. `tests/emporium_test.gd`.
- Amelia beside Oliver: `scripts/amelia_companion.gd`, added to every walkable scene by `exterior_home.gd`; `together()` says in which scenes the story has her with him, and she also appears in any scene as soon as she speaks. No collision. Test: `tests/amelia_companion_test.gd`.
- Farm, Riverbank, College, Neighbourhood: `scripts/{farm,riverbank,college,neighbourhood}.gd` on `scripts/coast_scene.gd`, walkable ground in `data/<name>_collision.json`. `LOOKS` in `coast_scene.gd` is the list of things Oliver can look at (a caption, not the dialogue box). Test: `tests/new_places_test.gd`.
- Old Mill, Town Hall, Mountain Trail, School Garden, Campground: the same way, but not on the town map (no `zone` in `data/locations.json`). Each is entered from the scene beside it by an `EXITS` entry: Riverbank (stepping stones), Town Square (pavement past the Town sign), Viewpoint (gap in the trees at the top), College (lawn past the bicycle), Lake south-east (between the bushes). `tests/hidden_places_test.gd` walks in and out of all five.
- A forest obstacle painted in its scene's own picture has a cleared picture and an `"open"` block in `data/woodland/<id>.json` (ground, cut-outs, spawns, remarks); `woodland_scene.gd` applies it when the route opens, also with Oliver standing there. `tests/woodland_cleared_test.gd`.
- `"props"` of a person in `data/people.json` stand by them and are there only when they are (`scene_people.gd`).
- Birds: `scripts/birds.gd` (`PLACES` says where). Swallows cross the town map now and then and gulls circle its beach and viewpoint; in the Beach and Viewpoint scenes gulls also stand on the ground, fly up when Oliver or Charlie comes near, and land again later. They cannot be clicked, block nothing and are not saved.
- Arriving: Oliver faces into the scene, away from the gate, path or door he came through (`PlayerCharacter.facing_in`, used by `exterior_home.gd` and `room.gd`). A scene sets `ARRIVES_FACING` for an entrance where that is not the way in. So coming out of a building he faces down, away from its door. Test: `tests/arrival_facing_test.gd`.
- Fishing: `scripts/fishing.gd`, added by `coast_scene.gd` to every scene named in `data/fish.json` ("shoals": the lake's four blocks and the beach). That file holds the 12 kinds (lightest, heaviest, how often, how hard they pull, fame), the spots (the pier, the cove, the wet sand), what a side quest wants and Walter's wagers. `scripts/fishing_log.gd` picks and weighs a fish and keeps the catches in `world_state.fishing` (caught, fame, wager); `scripts/fish_shoal.gd` draws the fish in the water; `scripts/ui/fishing_panel.gd` draws the bars, the card and the fish book. Fishing needs the item `walter_rod`, from S07, not `fishing_rod`, which mends the bridge in EV-MQ-009. The pictures of both anglers are cut by `tools/cut_fishing.gd`. Test: `tests/fishing_test.gd`, which also measures how many of each kind a careful, a slow and a careless player lands.

## Forest Edge and Cave Entrance

- Their solid areas come from `data/forest_collision.json` and `data/cave_entrance_collision.json`: change `walk` (the ground's outline) or `blocks`, then run `tools/walk_outline.gd -- forest cave_entrance`. Do not run `scripts/gen_area_collision.py` or `scripts/build_visual_scenes.py` for these two: they belong to the old pictures.

### The storyboard film (being made, not in the game yet)

`scripts/cutscenes/opening_story.gd`: twelve paintings in thirty seconds with the lines of the owner's storyboard. A shot whose painting is not in
`assets/cutscenes/story` yet is left out. When all are there, `FILM` in `scripts/ui/story_curtain.gd` points to it instead of `opening_film.gd`.
A recorded line goes into
`assets/audio/cutscenes/voices/` under the name of its shot, with the track that `node tools/make_lip_track.mjs <voice> <shot>.json` makes; the shot then lasts as
long as the voice, and a face listed in `FACES` speaks it. Checked by `tests/opening_story_test.gd`. `scripts/cutscenes/opening_3d.gd` with `toon`, `leaves`, `ink` and `figure.gdshader` is the 3D sample the owner passed over; nothing uses it.

## Windows build and installer

`export_presets.cfg` holds the preset "Windows"; what must not ship is in its `exclude_filter` (docs, tools, tests, the licensed townsperson sprites, unfinished films).
Take a sprite out of that list only when a scene uses it. The Windows part of Godot's export templates (same version as the editor) lies in
`build/templates/windows_release_x86_64.exe`; `build/` is not in git.

1. `godot --headless --path . --export-release "Windows" build/windows/Evervale.exe`
2. Compile `tools/installer/evervale.iss` with Inno Setup 7: it makes `build/Evervale-Setup.exe`. Raise `Version` there and the two versions in the preset together.

The installed game keeps its saves in `%APPDATA%/Godot/app_userdata/Evervale`, the same place the editor uses; uninstalling leaves them.
