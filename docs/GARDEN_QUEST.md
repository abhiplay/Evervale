# A Garden of Our Own (EV-MQ-002) and Something in the Mud (EV-EVT-010): build contract

Source: the design document ("Evervale Gameplay and Game Events Design Document", sections 3 and 5). Decisions by the owner on
2026-12-02: the shed is at the **Community Garden**, which is the map place with id `greenhouse` (renamed); the quest starts after a
first night's save and a watered plot, so **sleeping and one watered garden plot are built too**; the mud event is built too.

This file is the contract between the parts. Every part reads and writes only what it owns.

## The flow (mission `EV-MQ-002`, `data/missions.json`, main, after M03)

| Step (until) | Where | What happens |
|---|---|---|
| `flag:garden_plot_watered` | cottage front garden | Oliver waters the plot with the starter kit. |
| `day:2` | bedroom upstairs | Oliver sleeps: fade, day 2, **save**. In the morning Amelia asks for three wildflower types and the old watering can (sets `garden_quest_given`). |
| `flag:henry_shed_told` | Town Square | Henry (VIL-01) remembers the old community garden shed, says it is unlocked for them, and the map pin appears (the destination marker on the Community Garden place). |
| `flag:garden_flowers_done` | Forest | Three kinds of wildflower on marked patches: bluebells, meadow daisies, wild lavender. |
| `item:watering_can` | Community Garden | The old watering can in the shed. **EV-EVT-010** fires on the first approach to the shed zone. |
| `flag:garden_decorated` | cottage front garden | Three decoration sockets, planted with Amelia (one flower type each). Outcome below. |

Outcome when `garden_decorated` is set (cottage part does it, once): Amelia affinity +15 (`SaveSystem.add_affinity("amelia_bennett", 15)`),
`"greenhouse"` added to `discovered_locations`, flag `evt010_ready`, visual upgrade (the three planted sockets stay), notification,
`MissionTracker.update()`.

## Names everyone must use

World-state flags (`SaveSystem.state.world_state`): `garden_plot_watered`, `garden_quest_given`, `henry_shed_told`,
`garden_flowers` (Array of item ids picked), `garden_flowers_done`, `shed_opened` (the can was taken), `garden_sockets` (Array of
socket ids "1","2","3" done), `garden_decorated`, `mud_seen` (Array of "footprints","fabric","tree"), `mud_event_done`, `evt010_ready`.
Items (already in `data/items.json`, icons in `assets/items/garden_*.png`): `wildflower_bluebell`, `wildflower_daisy`,
`wildflower_lavender`, `watering_can`. Clues (already in `data/clues.json`): `EV-CL-001` footprints, `EV-CL-002` fabric and folded
paper, `EV-CL-003` carved tree symbol. Scenes: `exterior_home` (cottage front garden), `bedroom_upstairs`, `town_square`,
`forest`, `community_garden` (new: `scenes/CommunityGarden.tscn`, `scripts/community_garden.gd`, `MAP_PLACE = "greenhouse"`).
Helpers already in `scripts/save_system.gd`: `add_item`, `remove_item`, `add_clue`, `add_affinity`. New condition kinds in
`MissionTracker`: `day:N`, `item:<id>`, `location:<id>`. Objective text may use `{flowers_picked}` and `{sockets_done}`.

## Rules for every part

- Follow CLAUDE.md. Smallest safe change; do not touch files you do not own; do not revert other changes in the working tree.
- **No `class_name` in new scripts and no new image files** (a parallel import would race): load scripts by path
  (`preload`/`load`/`extends "res://..."`) and draw placeholder art in code or reuse existing imported textures.
- Placeholder art is allowed but must be honest: say so in the script header and in your report; never claim it looks finished.
- Data in JSON, behaviour in scripts. Every interaction needs clear feedback (prompt, dialogue line or notification).
- Everything must be saved in `world_state` and survive leaving and re-entering a scene; each trigger writes its flag before it
  grants rewards and checks the flag first.
- Tests: standalone `extends SceneTree` scripts in `tests/`, run with
  `& "C:\Users\IT\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/<name>.gd`.
  Test scripts compile before autoloads exist: fetch autoloads with `root.get_node("/root/SaveSystem")` and load scripts at run time.
  Do not run `--import`. Use `Write`/`Edit`, not `Set-Content` (BOM); no Python on this machine.

## File ownership

| Part | Owns |
|---|---|
| Sleep and the morning request | `scripts/bedroom_upstairs.gd`, `tests/sleep_test.gd` |
| Journal screen | `scripts/ui/journal_screen.gd`, `scripts/ui/main_hud.gd` (the journal branch only), `tests/journal_test.gd` |
| Cottage garden (plot, sockets, finale) | `scripts/garden_quest.gd`, one hook line in `scripts/exterior_home.gd`, `tests/garden_cottage_test.gd` |
| Woodland: forest flowers, Community Garden scene, shed, mud event, Henry | `scripts/forest_flowers.gd`, one hook line in `scripts/forest.gd`, `scripts/community_garden.gd`, `scenes/CommunityGarden.tscn`, `data/community_garden_collision.json`, `scripts/mud_event.gd`, the `greenhouse` entry's `scene` in `data/locations.json`, Henry's entry in `data/people.json`, `tests/community_garden_test.gd` |
| Already done (do not edit) | `data/missions.json`, `data/items.json`, `data/clues.json`, `data/destinations.json`, `scripts/mission_tracker.gd`, `scripts/game_data.gd`, `scripts/save_system.gd` |


## As built (2026-12-02): what differs from the design, and what is placeholder

- **Marks.** Where the plot is to be watered, and where each flower he carries is to be planted, a gold ring, a faint picture of the flower and an arrow show the spot (`Mark` in `scripts/garden_quest.gd`).
- **Order of steps.** The steps run: Amelia asks for it at home the morning after the first night (`garden_asked`, `scripts/first_evening.gd`); water the plot; rest until Amelia has asked (`garden_quest_given`, set by the first night slept with the plot watered, so an early night does not stall the quest); ask around in town (Amelia names nobody, the neighbours point to Henry, and Henry knows about the flowers and the can); flowers (the map marks the Forest and the Community Garden); the can (the mud event fires on the first approach to the shed); decorate. Flowers are picked in the Forest (three of the painted patches that are reachable), the shed and the mud event are at the Community Garden.
- **Not built.** Coco does not travel with Oliver or react in the mud event (there is no follower system). The 90-second hint comes from Oliver, not Amelia, and the "highlighted branch" is a brighter glint. `EV-MQ-003` (returning the can) is not built, so no main mission is on after this one. "Community Garden discovered" is mostly symbolic: the place can be entered from the start, and entering also discovers it.
- **Placeholder art (needs painting, see `docs/Evervale_Asset_List_Garden_Quest.xlsx`).** The Community Garden is `forest.webp` with a shed cropped from `home_exterior.png`; the plot, flowers, pots and the three clue props are drawn in code; the four item icons are simple drawn shapes (`assets/items/garden_*.png`); the journal screen is drawn in code in the HUD's style.
- **Placement.** The flower patches are at the three reachable painted patches in the Forest (the ones nearer the entrance sit inside trees).


## Playtest (2026-12-02)

Two playtests with real simulated input in a visible window (drivers: `tests/playtest_lib.gd`, `tests/playtest_garden_quest.gd`, and the replay `tests/replay_lib.gd`, `tests/replay_garden.gd`; they need a window and are not part of the automatic suite). The first found no blockers and 14 issues; the fixes are in and the replay confirmed them. Changes made because of it: the shed stays locked until the mud event is done (all three clues seen) and stays quiet for a moment after the event intro; the finale shows "Amelia +15 affinity" first and completes the mission 2.6 s later (a new notice replaces the one showing); sockets appear only once the flowers are gathered; Henry has a "?" marker and a short reminder line, and his map-pin notice waits for his lines to close; the bed ignores presses for a second after the morning line; J opens the Journal. Known and left: the HUD title can touch the expand arrow in the Community Garden, the cottage plot is walk-through, Oliver can stand on the painted shed in the cottage garden, and the objective panel can cover map labels.

## The woman at the shed (EV-MQ-003, 1 January 2027)

Asked for by the owner. When Oliver comes back with the can, a hooded woman stands over the photograph on the workbench. She sees him and runs up the north path, and night falls (`shed_woman_seen`). He puts the can back, goes home and tells Amelia, who has waited up (`shed_woman_told`); he sleeps (`shed_night_over`), and the next day the two of them look through the journal, the photograph and the flower together. They wonder who the Hales were and who the woman is, and Oliver goes to ask Elder Ashby. Code: `scripts/shed_stranger.gd`; the words on the bench: `scripts/community_garden.gd`; test: `tests/shed_stranger_test.gd`. Nobody says who she is, and Amelia has not seen her: her own first sight of her is still the reflection in the cabin.

Marks: whoever the objective is about has a gold mark over their head, and whoever has a side quest to give or to go on with has a blue one (`scripts/talk_marks.gd`). An objective step names its people with `talk` in `data/missions.json`: `{person id: condition}`, where the mark goes once the condition holds, and `amelia` is Amelia at home.
