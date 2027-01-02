# Evervale build phases P0 to P8 (guide)

Compiled 2026-12-18, brought up to date 2026-12-28 after P4 to P8 were built. From `docs/STORY_CANON.md`, `docs/DESIGN_DELTA.md`, `docs/P1_CONTRACT.md` to `docs/P8_CONTRACT.md`,
`docs/WOODLAND_NETWORK.md`, `docs/CABIN_ART_NOTES.md`, `docs/ASSETS_NEEDED.md`, `data/missions.json` and `tests/`.
Reveal rule kept: player-facing and public wording never names the hooded woman, never calls the daughter by that title, and never states the hidden place or the thing that takes memories as fact.

## What "P" means

"P0 .. P8" is the numbering of the build phases. `docs/FULL_GAME_BUILD_PLAN.md` defines P4 to P8 and divides them into work packages WP0 to WP8;
each phase from P1 on has a contract, `docs/P<n>_CONTRACT.md`, and those of P4 to P8 were written after the build and describe what is in the game.
P0 has no document of its own: its row is inferred from DESIGN_DELTA ("Foundations" and the start of Slice 1). P8 as a whole is the plan's proposal (D18),
because the canon says only "postgame festival".

## Phases table

| Phase | Name / goal | Contents | Status today | Art needed |
|---|---|---|---|---|
| P0 | Foundations and arrival (inferred; not defined in the docs yet). Closest evidence: DESIGN_DELTA "Foundations" and Slice 1 start | Arrival opening EV-EVT-001, mission EV-MQ-001 A New Home (stored in `data/missions.json` as `M01 A New Beginning`, cutscenes CS-001..003), home, pets Coco and Charlie, Oliver as player, save system, HUD, world map, town | Done (playable; M01 exists under the old id, no `EV-MQ-001` key in the data) | Existing home and town art is in; nothing blocking |
| P1 | A Garden of Our Own and The Forgotten Shed; evidence and photo system | EV-MQ-002 (garden, shed, wildflowers, EV-EVT-010 Something in the Mud), EV-MQ-003, clues EV-CL-001..004, photo EV-PH-01, `data/evidence.json`; contract `docs/P1_CONTRACT.md`; Community Garden scenes | Done (tests: `community_garden_test`, `garden_quest_flow_test`, `evidence_test`) | Delivered. Still wanted: real photograph backs, replace `photo_placeholder.png` |
| P2 | A Name from the Past | EV-MQ-004; Elder Ashby, Rose, village noticeboard, favours `fav_message`/`fav_poster`/`fav_lamp`, flags `elder_spoken`, `hale_path_done`, `northern_trail_rumour`; contract `docs/P2_CONTRACT.md` | Done (tests: `elder_people_test`, `favours_test`, `name_mission_test`) | Delivered: Elder Ashby and Rose sprites and portraits, noticeboard. Wanted: Elder Ashby walk art, Elder props |
| P3 | Signs on the Trail and the Woodland network | EV-MQ-005, puzzle EV-PZ-001 (LEAF > FENCE > LENS), trail cache, item EV-IT-021 Trail Cache Key, partial cabin map, flags `north_trail_open`, `cabin_route_known`; Woodland scenes W01..W21 (`docs/WOODLAND_NETWORK.md`); reusable `scripts/puzzle.gd`; contract `docs/P3_CONTRACT.md` | Done (tests: `trail_mission_test`, `trail_signs_test`, `symbol_puzzle_test`, `trail_flow_test`, `puzzle_test`, `woodland_network_test`). Routes past W06 open with EV-MQ-008 (P4) | Wanted: carved leaf scene art, trail cache closed/open, symbol button faces, real partial cabin map, W02/W05/W06 overgrowth blockers, cleared-state art |
| P4 | Hale Cabin hub | EV-MQ-006 The Cabin on the Map, EV-MQ-007 Five Moments (EV-PZ-002, cabinet key EV-IT-031, Silas's notebook EV-CL-005), EV-MQ-008 What Silas Hid (EV-PZ-003, unsent letter EV-CL-006; opens `woodland_deep_open` and `woodland_passage_open`). W06 and the new `HaleCabinInterior`; contract `docs/P4_CONTRACT.md` | Done with placeholder words and some code-drawn art (tests: `hale_cabin_test`, `cabin_interior_test`, `cabin_flow_test`) | Clock art, a cabinet (a chest stands in), notebook pages, item icons |
| P5 | Across the River | EV-MQ-009: the old bridge in W12 (fishing rod, or rope and stone), river stones EV-PZ-004 (moon, leaf, wave), locket, child's drawing, specimen list, clue EV-CL-007. W07, W08, W12, W13; contract `docs/P5_CONTRACT.md` | Done with placeholders (tests: `river_crossing_test`, `river_flow_test`) | Broken bridge, carved stones, locket and drawing images, icons |
| P6 | The Living Garden | EV-MQ-010: five memory plants from the woods or the Community Garden's cutting tray, herbarium EV-PZ-005, the recess behind the rose arch, clue EV-CL-008; opens `woodland_hidden_trail_open`. W09, W14, W15, W17 to W19; contract `docs/P6_CONTRACT.md` | Done with placeholders (tests: `living_garden_test`, `memory_tray_test`, `garden_flow_test`) | The five plants, tray, pressing stand, thorn wall W17/W19 |
| P7 | Remember Evervale (up to the promise) | EV-MQ-011 steps 1 to 7: evidence board EV-PZ-006 A to C, the lantern, the old garden W20 at dusk, three ways to speak, the voices, EV-PZ-007, the promise; flags `evflag_090` to `evflag_095`; contract `docs/P7_CONTRACT.md` | Done with placeholders (tests: `connection_board_test`, `finale_test`, `finale_flow_test`) | The hooded woman (a placeholder figure), beds and flowers, Hollow-route barrier W20/W21 |
| P8 | Lantern evening, ending, credits, postgame (proposed, D18) | EV-MQ-011 steps 8 and 9, the credits, the cave mouth in W21 (`woodland_hollow_open`), what Rose, Henry and Elder Ashby say afterwards; contract `docs/P8_CONTRACT.md` | Done with placeholders (tests: `lantern_evening_test`, `ending_test`, `postgame_test`) | Lanterns, the daughter, the tall shape; real credits names |

## Between the phases

* **Optional small events (WP8):** `scripts/ambient_events.gd` in W06, W13, W18, the square, the Community Garden, the cottage front and the ground floor. No quest
  needs them (`docs/WP8_CONTRACT.md`, `ambient_events_test`).
* **Puzzle tiles:** `scripts/ui/puzzle_glyphs.gd` draws every tile of EV-PZ-001 to 007 in code; EV-PZ-002 shows the real photographs (`puzzle_tiles_test`).
* **Moving water:** `scripts/water_flow.gd` with `shaders/flowing_water.gdshader`. Which water, and which way it runs, is in `data/water_areas.json`, by picture; a picture
  without an entry has none. The two caves keep their own `shaders/cave_water.gdshader` (`water_flow_test`).
* **Walking in the woods:** click-to-walk in `scripts/woodland_scene.gd` keeps to the middle of the lanes and goes round the bends (`woodland_lanes_test`).

## Playing from the end of Act I

`tools/act1_end_save.gd` puts a save from the end of Act I in place of yours, so the later phases can be played by hand. It copies your save first and refuses to
run while an earlier copy is still there. Close the game before you run it. With `-- restore` at the end it brings your own save back.

```
Godot --headless --path . -s res://tools/act1_end_save.gd
Godot --headless --path . -s res://tools/act1_end_save.gd -- restore
```

## Current focus and next step

* P0 to P8 are built: the game can be played from a new game to the credits, with placeholder words and art in P4 to P8.
* `tests/whole_game_test.gd` plays EV-MQ-005 to the end of the game on one save. Act I before that has its own flow tests.
* Next: the owner's words and the art (`docs/ASSETS_NEEDED.md`).

## Open questions

* `EV-MQ-001` is not a key in `data/missions.json`; the arrival mission is stored as `M01`.
* The world map's "Hale Cabin" label sits on a domed mansion in the painting.
* The cave leaves by its own exit, not back to W21.
* The `clearing_tool` is the old saw in W03. Oliver cuts the trunk between W02 and W04 with it during EV-MQ-005; the drawing inside shows him the little door in W05, which is behind leaves until then (`scripts/trail_signs.gd`, `tests/fallen_trunk_test.gd`).
