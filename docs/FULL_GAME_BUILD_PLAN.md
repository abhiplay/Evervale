# Evervale full-game build plan: P4 to P8 with placeholders

Written 2026-12-22 by the lead designer and tech lead pass of the "build the whole game with placeholders" workflow. The workflow was read-only: this file is the only project file written.

**Sources.** CLAUDE.md, `docs/STORY_CANON.md`, `docs/PHASES_GUIDE.md`, `docs/P1/P2/P3_CONTRACT.md`, `docs/WOODLAND_NETWORK.md`, `docs/WOODLAND_CONTRACT.md`, `docs/CABIN_ART_NOTES.md`, `docs/ASSETS_NEEDED.md`, `docs/DESIGN_DELTA.md`, `docs/EVERVALE_MASTER.md` and `docs/TECHNICAL_BASELINE.md`. I also read the running project: `data/missions.json`, `data/puzzles.json`, `data/evidence.json`, `data/woodland/W06.json`, `scripts/woodland.gd`, `scripts/woodland_scene.gd`, `scripts/exterior_home.gd`, `scripts/cave_interior.gd` and `scripts/trail_signs.gd`. The research reports gathered for this workflow (story, tech, audit) fill in the rest.

**Goal.** Make the whole game playable from a new game to the credits, using placeholder art wherever art is missing. Everything is built inside the existing architecture. P4 to P8 each get a contract in the shape of `docs/P3_CONTRACT.md`.

**Reveal rule (applies to every player-facing string in this plan and in the build).**
- Never name the daughter. Her identity is in `docs/STORY_CANON.md` and is INTERNAL.
- Never call her by the guardian title.
- Never state as fact the hidden place under the village or the thing that takes memories.
- In player text, before the finale and after it, she is "the hooded woman", "the daughter" or "Arthur's daughter".
- This workflow's rule is stricter than canon. STORY_CANON allows her name after EV-FLAG-090. **This plan never allows it**, and that includes the finale and the ending.
- Internal names in this file are marked *(internal)*.

---

## 0. Preface: owner actions before any build work (the decisions follow in section 1)

1. **Commit or branch first.** About 553 paths are uncommitted (287 untracked). HEAD `411ebe6` does not contain the playable Act I. Every package below assumes a clean commit of today's working tree to branch from.
2. **Known failures from before this plan.** These are not regressions. Do not "fix" them inside a phase package.
   - `woodland_network_test`: `W04-fallen-tree-crossing.png` is 1671x941. This is an art defect.
   - `reading_corner_depth_test`: stale, because `Reading_rug` no longer exists.
   - `library_test` and `walk_speed_test`: time out at 150 s.
   - `garden_cottage_test`: passes, but logs a freed-instance error at `scripts/scene_walkers.gd:42`.
3. **Docs conflicts to know about.** These are reported, not fixed here:
   - `TECHNICAL_BASELINE.md` is all "to be inspected". The verified values are Godot 4.7.2, gl_compatibility, 960x540, main scene `res://scenes/StartScreen.tscn`, the autoloads GameData, SaveSystem, HudEvents and Hud, and `SAVE_VERSION` 3.
   - `KNOWLEDGE_TREE.md`, the `missions.json` `_note`, and `DESIGN_DELTA.md` (Community Garden, M02/M03) are stale.
   - `locations.json` names `forest_cabin` "Silas Lab", while canon has the Hale cabin.
   - PHASES_GUIDE puts PH-04 at the river. STORY_CANON puts all five photos at the cabin.
   - The trail runs "north" in canon/P2 but west to east in the build.
   - ASSETS_NEEDED asks for a villain brief, but canon says no villain.

---

## 1. Decisions needed (each has a recommended default; the build proceeds on the default unless the owner overrides it)

| # | Decision | Recommended default (used by this plan) |
|---|---|---|
| D1 | What sets `woodland_deep_open` | **EV-MQ-008 completion.** WP0 adds `"missions_done": ["EV-MQ-008"]` to `ROUTES.woodland_deep_open` in `scripts/woodland.gd`; it is a one-line change that `is_open` already supports. The route is derived from completion, so no reward can be missed and leave P5 deadlocked. The MQ-008 reward also writes the flag, as a belt-and-braces step. "Bridge route unlocked" then means the W02<->W12 edge to the Riverside Crossing, and `woodland_passage_open` (whose `also` needs deep_open) opens at the same moment |
| D2 | What opens the cabin door | `trail_cache_key` (EV-IT-021), but only once EV-MQ-006 is the active mission or later. The W06 door becomes a real exit to a new interior scene |
| D3 | W06 picture | Keep `W06-hale-cabin.png`, because its polygons are authored to it. `hale_cabin_exterior.webp` stays stored |
| D4 | Where the photos are found | Follow canon. The cabin display holds **PH-02 to PH-05** and **one empty frame**, which PH-01 (already found in the shed, MQ-003) fits. This makes "all five photos" true without a duplicate. PH-04's river role becomes a zoom-point clue for EV-PZ-004 |
| D5 | The EV-PZ-002 circular dependency (the notebook dates are the mission's own outcome) | The puzzle is solvable from the back symbols and the daughter's age. The notebook dates appear only in hint 3 as "Silas would have dated these", with no notebook needed |
| D6 | Answers to EV-PZ-003, 004 and 005 | 003: 9:15, `[h9, m15]`. 004: moon > leaf > wave, the canon listing order, with a clue on the PH-04 zoom point. 005: order of bloom through the year, with the clue in the specimen list (see P6) |
| D7 | Memory plants (MQ-010) and memory flowers (MQ-011) | **The same five plants.** They are gathered in MQ-010 and planted in the five beds of the Ancient Garden in MQ-011 (EV-PZ-007). PROPOSED placeholder names: Hearthroot (Belonging), Twinheart (Love), Emberveil (Sacrifice), Clearwort (Truth), Lantern lily (Promise) |
| D8 | The MQ-009 "bridge" | A **broken creek footbridge in W09 Creekside Path**, drawn in code. Fix it with the fishing rod (hook the drifted plank back) OR with repair materials (rope + stone). The W12 plank bridge stays as it is ("kept in repair"), and the uncanny hint is kept |
| D9 | Herbarium and river cache locations | River cache: **W09**, under the stepping stones, opened by EV-PZ-004. Herbarium stand and the hidden recess with EV-CL-008: **W19 Hidden Garden Entrance**, by the rose arch |
| D10 | Finale location and when `woodland_hollow_open` opens | The finale happens at **W20 Ancient Garden** with a dusk tint. It is gated by carrying the cabin's lantern; there is no world clock. `woodland_hollow_open` keeps its current rule (EV-MQ-011 done), so W21 is **postgame** |
| D11 | Where W21 leads; the temple | The W21 mouth leads to the live painted `CaveInterior.tscn` (spawn `from_W21`). The cave's forest-way exit is re-pointed back to W21. `temple_stairs_open` stays unset ("The stone door will not move"). The temple remains an island for a later decision |
| D12 | Tool givers | **Optional pickups.** `miners_tool` comes from the W13 Fisherman's Rest shed and opens W11. `machete` comes from the W14 Abandoned Shelter and opens W17 from W16. `clearing_tool` stays ungiven, because `cabin_lead_known` already opens W02-W04. No main step needs a tool |
| D13 | Three tones against two approach flags | Respectful sets EV-FLAG-091. Guarded sets EV-FLAG-092. Open (the third tone) sets neither. All three reach the same truth. The tone is saved in `state.story_choices.finale_tone` |
| D14 | EV-PZ-006 UI | Three 2-slot symbol puzzles (`EV-PZ-006-A/B/C`) on the cabin table, data only. EV-FLAG-090 is set when all three are solved. A real connection-board UI comes later |
| D15 | Clock UI for EV-PZ-003 | A symbol_puzzle data hack: two slots, with eight distinct hour/minute ids. A clock-face screen comes later |
| D16 | Notebook, letter and confession text | All text is written placeholder copy (below), shown as `{"type":"letter"}` views. Notebook pages 4, 5 and 8 are **never shown**. Pages 1-3, 6 and 7 may be added as image views only after the P4 agent views each one and confirms there is no reveal text. `letter_unsent.png` was checked and is safe |
| D17 | Player-facing renames needed by the reveal rule | EV-MQ-011 title **"Remember Evervale"**. The PH-05 back symbol id becomes `tree`, captioned "Old tree". W21 `name` becomes "Cave Mouth" and its label "The cave mouth". `locations.json` `hollow_cave` becomes "Old Cave". MQ-007's canon criterion, which uses her name *(internal)*, becomes "the daughter's age". The flower "Sacrifice" is captioned without a name |
| D18 | P8 meaning | PROPOSED: **ending, credits and postgame.** The lantern evening and the ending image are the last steps of EV-MQ-011, which follows canon (MQ-011 lists "lantern evening"). P8 builds the ending sequence, the return to the title with the credits panel open, the W21 postgame link, the festival talk, optional events and release polish. No new main mission id is invented |
| D19 | `forest_cabin` map place | Rename it "Hale Cabin". Set `scene` to `res://scenes/woodland/W06.tscn`, spawn `from_W05`, `unlock_when: ["visited:hale_cabin_interior"]`, so the cabin becomes a map hub after MQ-006 |
| D20 | Owner-only, untouched by this plan | Evelyn's fate (`characters.json` evelyn_hale "Arthur's daughter; 29" conflicts with canon). A name for Arthur's wife. The storm date: placeholder text says "the night of the first autumn storm". Whether Silas appears. The canon opening (car arrival) |
| D21 | Windowed playtest save | A test tool `tests/tools/act1_end_save.gd` **backs up** `user://evervale_save.json` to `user://evervale_save.before_playtest.json` before it writes an end-of-Act-I save. It runs only when the owner launches it |

---

## 2. Work packages (dependency order; one agent each; file ownership is exclusive)

```
WP0 engine hooks ─┐
                  ├─> WP2 P4 cabin ──┐
WP1 data spine ───┤   WP3 P5 river   ├─> WP7 whole-game test + docs
                  │   WP4 P6 garden  │
                  │   WP5 P7 finale ─┤  (WP5 integration test needs WP2 merged)
                  │   WP6 P8 ending ─┘
                  └─> WP8 optional events and polish (after WP2..WP5)
```
WP0 and WP1 run in parallel. WP2 to WP6 run in parallel once both are merged. WP7 runs last. WP8 is optional and runs after WP2 to WP5.

| WP | Title | Owns (only these files) | Depends |
|---|---|---|---|
| WP0 | Shared engine hooks | `scripts/woodland.gd` (ROUTES.woodland_deep_open `missions_done` only, D1), `scripts/woodland_scene.gd` (data `"scripts"` key; exit `"scene"` key; remove the hard-coded trail_signs hook), `data/woodland/W03.json`, `W04.json`, `W05.json` (add `"scripts": ["res://scripts/trail_signs.gd"]` only), `scripts/puzzle.gd` (`seen_flags` fallback), `scripts/ui/symbol_puzzle.gd` (definition `solved_text`; definition `captions_only` draws no glyph box for unknown ids, optional), new `tests/woodland_hooks_test.gd`, new `tests/puzzle_generic_test.gd` | none |
| WP1 | Data spine | `data/missions.json` (EV-MQ-006..011 appended; `_note` refreshed), `data/items.json`, `data/evidence.json`, `data/clues.json`, `data/puzzles.json`, `data/destinations.json`, `data/cutscenes.json`, `data/hud.json` (chapters 2-6), `data/locations.json` (D17, D19), `data/woodland/W21.json` (name and label strings ONLY), `scripts/mission_tracker.gd` (`{plants_found}` counter only), `scripts/game_data.gd` (only if validation rejects a new field), new `tests/spine_data_test.gd`, new `tests/reveal_rule_test.gd` | none |
| WP2 | P4 Hale Cabin hub (EV-MQ-006..008) | new `scripts/hale_cabin.gd` (W06 node), new `scripts/hale_cabin_interior.gd`, new `scenes/HaleCabinInterior.tscn`, new `data/hale_cabin_interior_collision.json`, `data/woodland/W06.json`, new `tests/hale_cabin_test.gd`, `tests/cabin_interior_test.gd`, `tests/cabin_flow_test.gd` | WP0, WP1 |
| WP3 | P5 Across the River (EV-MQ-009) | new `scripts/river_crossing.gd`, `data/woodland/W07.json`, `W08.json`, `W09.json`, `W13.json`, new `tests/river_crossing_test.gd`, `tests/river_flow_test.gd` | WP0, WP1 |
| WP4 | P6 The Living Garden (EV-MQ-010) | new `scripts/living_garden.gd`, new `scripts/memory_tray.gd`, one guarded `add_child` line in `scripts/community_garden.gd`, `data/woodland/W12.json`, `W14.json`, `W15.json`, `W17.json`, `W18.json`, `W19.json`, new `tests/living_garden_test.gd`, `tests/memory_tray_test.gd`, `tests/garden_flow_test.gd` | WP0, WP1 |
| WP5 | P7 Remember Evervale (EV-MQ-011 up to the new pact) | new `scripts/connection_board.gd` (loaded by the cabin interior; see WP2 hook), new `scripts/finale.gd`, `data/woodland/W20.json`, new `tests/connection_board_test.gd`, `tests/finale_test.gd`, `tests/finale_flow_test.gd` | WP0, WP1; the flow test needs WP2 merged |
| WP6 | P8 ending, credits, postgame | new `scripts/lantern_evening.gd` + one guarded hook line in `scripts/town_square.gd`; new `scripts/ending_sequence.gd` + one guarded hook line in `scripts/exterior_home.gd`; a credits-on-return hook in `scripts/start_screen.gd`; `data/credits.json` (placeholder roles); `data/woodland/W21.json` (exit only, after WP1); `scripts/cave_interior.gd` (spawn `from_W21`, forest-way exit re-pointed); `data/people.json` (post-pact lines_when only); new `tests/lantern_evening_test.gd`, `tests/ending_test.gd`, `tests/postgame_test.gd` | WP0, WP1 |
| WP7 | Whole-game test and docs | new `tests/whole_game_test.gd`, new `tests/tools/act1_end_save.gd`, new `docs/P4_CONTRACT.md` .. `docs/P8_CONTRACT.md` (As built), `docs/PHASES_GUIDE.md`, `docs/TECHNICAL_BASELINE.md` | WP2..WP6 |
| WP8 | Optional: ambient events, Coco hints, polish | new `scripts/ambient_events.gd` attached via the `"scripts"` key in W06/W18 (edits to those JSONs coordinated after WP2/WP4 merge), `scripts/scene_walkers.gd:42` (freed-instance guard), `data/map_events.json` | WP2..WP5 |

Rules for every package (copied from P3):
- No `class_name`. Load scripts by path.
- **No new image files.** Placeholders are drawn in code or reuse delivered images.
- No `--import` is needed unless a delivered image has never been imported. If one hasn't, run the editor import once and say so.
- No edits outside the package's ownership.
- All state lives in `world_state`, `inventory`, `evidence` or `puzzles`.
- Every one-shot writes its flag first and checks it first. A reward missed by a crash is re-granted on the next visit.
- Each phase node exposes `func act(id: String) -> String` and `func _tick() -> void` so tests can drive it.
- The reveal rule applies to every string.
- Keep every existing test green, apart from the four known failures in section 0.
- Python is banned.

---

## 3. Shared system changes (WP0, WP1)

### 3.1 `scripts/woodland_scene.gd` (WP0)
- **Data-driven phase nodes.** In `_load_data`, read the optional `"scripts": ["res://scripts/x.gd", ...]`. In `_ready`, replace the hard-coded hook at line 101 with:
  ```gdscript
  for path in _phase_scripts:
      if ResourceLoader.exists(path):
          add_child(load(path).new(self))
  ```
  W03, W04 and W05 get `"scripts": ["res://scripts/trail_signs.gd"]`, so P3 keeps working. `trail_flow_test` and `trail_signs_test` must stay green.
- **Exit to a non-woodland scene.** In the exit builder (line 138), use `"scene": String(e.get("scene", Woodland.scene_path(String(e.get("to","")))))`. `requires` and `blocked_message` keep working unchanged.
- Note: `Woodland.is_open(flag)` already accepts any plain `world_state` flag, not just ROUTES keys (woodland.gd:145-164). Exits and interactables can therefore use `"requires": "cabin_door_opened"` with no change to woodland.gd.
- Test `tests/woodland_hooks_test.gd`. It uses the `dry_run` and `data_path` fixtures and asserts:
  - a fixture with `"scripts"` adds the node;
  - a missing script path is skipped without an error;
  - an exit with `"scene"` sets `last_go_to.scene` to that path;
  - an exit without it still resolves to a W scene;
  - W03 still gets `trail_signs`.

### 3.2 `scripts/puzzle.gd` and `scripts/ui/symbol_puzzle.gd` (WP0)
- `reveal_alternative(id)` uses `definition.seen_flags` (symbol to flag) when present. Otherwise it keeps the current `trail_symbol_%s_seen` behaviour.
- Definition key `solved_text`, default "The marks are in place.".
- Unknown symbol ids already draw a plain square with the `names` caption. This is the placeholder for photos, clock values, stones and plants.
- Test `tests/puzzle_generic_test.gd`:
  - a 5-slot and a 2-slot definition from a fixture both solve;
  - `seen_flags` drives `reveal_alternative`;
  - `solved_text` is shown;
  - EV-PZ-001 behaviour is unchanged.

### 3.3 Mission tracker (WP1)
- `MissionTracker._fill` gets `{plants_found}`: the count of the five `plant_*` items in the inventory.
- No other engine change.
- **The chain rule:** `active_mission()` returns the first incomplete main mission and never skips, and empty `completion_conditions` never complete. So every mission below completes only on flags, items, clues or evidence that its phase node sets on the critical path.
- A save already at the end of Act I picks up EV-MQ-006 automatically on its next `MissionTracker.update()`, with no migration. `spine_data_test` asserts this.

### 3.4 Save migration
**None.** Every new key is a `world_state` flag, an inventory item, an evidence record, a puzzle record, or `story_choices.finale_tone` (`story_choices` already exists, save_system.gd:39). `current_chapter` already exists (save_system.gd:30); phase rewards set it to 2 through 6. `SAVE_VERSION` stays 3.

### 3.5 Flag names for canon EV-FLAG ids (WP1 defines them; phases set them)

| Canon id | world_state key | Set by |
|---|---|---|
| EV-FLAG-090 Truth Understood | `evflag_090_truth_understood` | connection_board.gd when 006-A/B/C are all solved |
| EV-FLAG-091 Respectful Approach | `evflag_091_respectful` | finale.gd, tone "respectful" |
| EV-FLAG-092 Guarded Approach | `evflag_092_guarded` | finale.gd, tone "guarded" |
| EV-FLAG-093 Garden Restored | `evflag_093_garden_restored` | finale.gd, with the pact |
| EV-FLAG-094 New Pact Established | `evflag_094_new_pact` | finale.gd |
| EV-FLAG-095 Five Flowers Restored | `evflag_095_five_flowers` | finale.gd when EV-PZ-007 is solved |

### 3.6 Reveal-rule test (WP1): `tests/reveal_rule_test.gd`
- **Files scanned (display fields only):**
  - `data/missions.json`: title, short_description, objectives, objective_steps.title and .description, journal_update, rewards.
  - `data/items.json`: name, description, view title and text.
  - `data/evidence.json` and `data/clues.json`: title, facts, text_alternative, back_note, zoom_points.text, and the card text fields.
  - `data/puzzles.json`: title, prompt, names, places, hints, accessibility_text, solved_text.
  - `data/people.json`: name, label, lines, lines_when lines, reminder_lines.
  - `data/woodland/*.json`: name, labels, lines, lines_open, blocked_message, blocker messages.
  - `data/locations.json` and `data/destinations.json`: name.
  - `data/hud.json`, `data/cutscenes.json` (title), `data/map_events.json`, `data/credits.json`.
  - Every dialogue JSON loaded by `couple_talk.gd`.
  - The `const` line arrays in the new phase scripts. Each phase script exposes `static func all_text() -> Array`, and the test reads it.
- **Banned** (whole words only):
  - her canon first name, `\b<name>\b` (take it from STORY_CANON; it is internal, so it appears only inside the test file);
  - `(?i)\bwitch\w*\b`, which does not match "switch" or "twitch";
  - `(?i)\bunremembered\b`;
  - case-sensitive `\bHollow\b`. Lowercase "hollow" is ordinary English and is allowed.
- Keys starting with `_` (`_note`) are never scanned.
- **Allowlist**, written as (file, field, string) and checked by a Grep of `data/` on 2026-12-22:
  - (`data/woodland/W05.json`, `W05_trail_cache.label`, "Hollow in the roots"): ordinary English.
  - Expected to be gone after the WP1 renames: W21 `name` "The Hollow Entrance", W21 `W21_hollow_mouth.label` "The Hollow mouth", and `locations.json` `hollow_cave.name` "Hollow Cave".
  - `characters.json` `hollow_witch` is excluded with the whole file.
  - The other hits are `_note` fields in `cave_interior_layout.json` and `rooms/temple_interior.json`.
- `characters.json` is excluded because it is never displayed (pause_menu_facts.gd). The test asserts that it is not read by any display script.
- The test must pass on day one. That is why WP1 renames W21 and `hollow_cave` (D17).
- A second check scans every notice emitted during `whole_game_test`.

---

## 4. Data spine (WP1): ids, records and snippets

### 4.1 Missions appended after EV-MQ-005 (category "main", `starting_character: "amelia_bennett"`, `repeatable:false`, `failure_allowed:false`)
Each step has one `until`. Destinations are in 4.6. Rewards and world_state_changes are text only; the phase nodes grant them.

**EV-MQ-006 "The Cabin on the Map"** (band "7-9", starting_location "forest")
```json
{"mission_id":"EV-MQ-006","doc_id":"EV-MQ-006","title":"The Cabin on the Map","category":"main","band":"7-9",
 "short_description":"The partial map leads to the Hale cabin. See what was left inside.",
 "starting_character":"amelia_bennett","starting_location":"forest",
 "availability_conditions":["mission_complete:EV-MQ-005"],
 "objectives":["Open the cabin, look through the study, the clock, the cabinet and the photographs."],
 "completion_conditions":["flag:cabin_door_opened","visited:hale_cabin_interior","flag:cabin_study_seen","flag:cabin_clock_seen","flag:cabin_cabinet_seen","flag:cabin_photos_taken","flag:cabin_reflection_seen"],
 "objective_steps":[
  {"until":"flag:cabin_door_opened","destination":"hale_cabin","title":"Open the Hale cabin","description":"The key from the trail cache may fit the cabin door."},
  {"until":"visited:hale_cabin_interior","destination":"hale_cabin","title":"Go inside","description":"The door is open."},
  {"until":"flag:cabin_study_seen","destination":"hale_cabin","title":"Look around the cabin","description":"Start with the table by the hearth."},
  {"until":"flag:cabin_clock_seen","destination":"hale_cabin","title":"Look around the cabin","description":"A clock hangs by the bookshelf."},
  {"until":"flag:cabin_cabinet_seen","destination":"hale_cabin","title":"Look around the cabin","description":"The chest under the window."},
  {"until":"flag:cabin_photos_taken","destination":"hale_cabin","title":"Look at the photographs","description":"Frames above the mantel. One is empty."},
  {"until":"flag:cabin_reflection_seen","destination":"hale_cabin","title":"Something in the window","description":"Amelia saw something in the glass."}],
 "rewards":["The cabin as a place to return to"],"world_state_changes":["cabin_hub_open"],
 "journal_update":"The Hale cabin was never truly abandoned. Four photographs waited above the mantel beside an empty frame the shed photograph fits. In the window glass, for a moment, someone stood behind us.",
 "cutscene_ids":["CS-004"],"dialogue_ids":[],"repeatable":false,"failure_allowed":false}
```

**EV-MQ-007 "Five Moments"**
- availability: `mission_complete:EV-MQ-006`.
- steps:
  1. "Lay out the five photographs" until `flag:puzzle_pz002_solved`. Description: "Put them in the order they were taken. The marks on the backs may help."
  2. "Open the cabinet" until `flag:cabinet_opened`. Description: "The small key from behind the frames."
  3. "Take what the cabinet holds" until `clue:EV-CL-005`.
- completion: the three conditions above.
- journal: "In order, the photographs follow a family through the years, and the last should not exist at all. Behind them, a key; in the cabinet, Silas's notebook."
- cutscene `CS-005` (the photograph changes, AMB-040 placeholder: the PH-05 hood shifts once, text only).

**EV-MQ-008 "What Silas Hid"**
- availability: `mission_complete:EV-MQ-007`.
- steps:
  1. "Read Silas's notebook" until `flag:silas_notebook_read`.
  2. "Set the clock" until `flag:puzzle_pz003_solved`. Description: "The third bell after dusk, and the sketch in the margin."
  3. "Take what the clock hid" until `clue:EV-CL-006`.
- completion: the three conditions above.
- rewards text: "The old trails past the cabin and the river crossing".
- world_state_changes: `woodland_deep_open`, `bridge_route_known`, `storm_date_known`.
- journal: "Silas wrote a letter he never sent: meet me at the old bridge after the third bell. The trails past the cabin are open to us now."

**EV-MQ-009 "Across the River"** (destination `creekside`)
- availability: `mission_complete:EV-MQ-008`.
- steps:
  1. "Find a way over the creek" until `flag:creek_bridge_fixed`. Description: "A footbridge on the Creekside Path has lost its plank. A fishing rod might hook it back, or rope and a heavy stone could make a crossing."
  2. "Read the river stones" until `flag:puzzle_pz004_solved`. Description: "Three carved stones in the water, like the ones in the fourth photograph."
  3. "Open the river cache" until `clue:EV-CL-007`.
- completion: `flag:creek_bridge_fixed`, `flag:puzzle_pz004_solved`, `clue:EV-CL-007`.
- journal: "Under the stones the girl in the photograph stood on: a locket, a child's drawing, and a list of five plants in Arthur's hand."

**EV-MQ-010 "The Living Garden"** (destinations `woodland_deep`, then `hidden_garden`)
- availability: `mission_complete:EV-MQ-009`.
- Starting it opens `woodland_hidden_trail_open` (W17<->W19) through the existing `missions_started` rule.
- steps:
  1. "Find the five plants on Arthur's list" until `flag:memory_plants_done`. Description: "({plants_found} of 5) They grow in the deep woods, or Amelia can raise them from cuttings at the Community Garden."
  2. "Arrange the herbarium" until `flag:puzzle_pz005_solved`. Description: "An old pressing stand by the rose arch. Press them in the order they bloom."
  3. "Search behind the arch" until `clue:EV-CL-008`.
- completion: the three conditions above.
- journal: "The five plants on Arthur's list all grew once in one garden. Behind the rose arch, Silas left one more letter, the hardest he wrote."

**EV-MQ-011 "Remember Evervale"** (D17; the canon title is internal)
- availability: `mission_complete:EV-MQ-010`.

| # | until | destination | title / description |
|---|---|---|---|
| 1 | `flag:evflag_090_truth_understood` | hale_cabin | "Put it all together" / "Lay the evidence out on the cabin table." |
| 2 | `item:lantern` | hale_cabin | "Take a light" / "The lantern on the mantel. The garden is far, and it will be dusk." |
| 3 | `flag:finale_met` | ancient_garden | "Go to the old garden at dusk" / "Bring the lantern and the five plants." |
| 4 | `flag:finale_tone_chosen` | ancient_garden | "Speak to the hooded woman" / "She is waiting by the dry fountain." |
| 5 | `flag:finale_voices_passed` | ancient_garden | "Stay together" / "Do not follow the voices." |
| 6 | `flag:evflag_095_five_flowers` | ancient_garden | "Restore the five beds" / "Belonging, Love, Sacrifice, Truth, Promise." |
| 7 | `flag:evflag_094_new_pact` | ancient_garden | "Make the promise" / "Not one keeper. All of us." |
| 8 | `flag:lantern_evening_done` | town_square | "Join the lantern evening" / "The village is gathering in the square." |
| 9 | `flag:ending_seen` | home | "Go home" / "Amelia and Coco are waiting at the cottage." |

- completion: all nine conditions.
- world_state_changes: the EV-FLAG keys and `woodland_hollow_open` (via missions_done).
- cutscenes `CS-006` (the hooded woman), `CS-007` (familiar voices), `CS-008` (the new pact), `CS-009` (lantern evening), `CS-010` (ending).

### 4.2 Items (`data/items.json`)
Placeholder convention for icons: `"icon": "res://assets/ui/hud/Icons/icon_inventory.png"` plus "Placeholder icon." in the description, unless an icon is named below.

| id | doc_id | name | category | icon / view | Given by |
|---|---|---|---|---|---|
| cabinet_key | EV-IT-031 | Small brass key | key | generic | EV-PZ-002 solved (WP2) |
| silas_notebook | EV-CL-005 | Silas's notebook | documents | view: 5 `letter` pages (4.7) | cabinet (WP2) |
| letter_unsent | EV-CL-006 | An unsent letter | documents | icon `res://assets/items/letter_unsent.png`; view `{"type":"image","image":"res://assets/items/letter_unsent.png"}` | clock compartment (WP2) |
| lantern | | Old lantern | personal | generic | cabin mantel, EV-MQ-011 step 2 (WP2) |
| rope | | Coil of rope | personal | `res://assets/items/rope.png` | W07 well (WP3) |
| stone | | Heavy flat stone | personal | `res://assets/items/stone.png` | W08 (WP3) |
| fishing_rod | | Old fishing rod | personal | generic | W13 fishing crate (WP3) |
| locket | EV-CL-007 | Small locket | personal | generic; view `letter` "A child's locket on a fine chain. Inside, a pressed flower and a tiny picture too faded to read." | river cache (WP3) |
| child_drawing | | A child's drawing | documents | view `letter` (4.7) | river cache (WP3) |
| specimen_list | | Arthur's specimen list | documents | view `letter` (4.7): the five plants, where they grow, when they bloom, what they were planted for | river cache (WP3) |
| plant_hearthroot / plant_twinheart / plant_emberveil / plant_clearwort / plant_lanternlily | | Hearthroot / Twinheart / Emberveil / Clearwort / Lantern lily | personal | generic | WP4 (woodland or tray) |
| apple, honey_jar | | Apple / Jar of honey | personal | `res://assets/items/apple.png`, `honey_jar.png` | WP8 optional (Coco and care, the festival); defined now so the icons are wired |

The existing `miners_tool` and `machete` are given by WP3 and WP4 (D12). Retired items (`hidden_box`, `letter_arthur`, `photo_box`, `pocket_watch`, `key_strange`, `doll_rag`) stay untouched.

### 4.3 Evidence and clues (`data/evidence.json`, `data/clues.json`; pattern of EV-CL-004 and EV-PH-01)
- **Photos.** All four are `kind:"photo"`, `placeholder:true`, `front: res://assets/items/photos/ph0N_front.png`, `back: .../ph0N_back.png`. The WP2 agent **must view each front and back image before wiring** and drop any image with baked reveal text, falling back to "Photo to come.".

| id | title | back_symbol | Zoom points |
|---|---|---|---|
| EV-PH-02 | "Outside the cottage" | FENCE | `fence` "The fence, freshly mended."; `window` "In the cottage window, a figure who is not in the picture." |
| EV-PH-03 | "Two men and a rare plant" | LENS | `notebook` "A notebook open on the bench, dated in a hand like Silas's, the autumn before the storm."; `roots` "The plant's roots curl in the same mark as the trail trees." |
| EV-PH-04 | "A girl at the river stones" | WAVE | `stones` "She stands on the first of three carved stones: a crescent moon. The next shows a leaf. The last, half under water, a wave."; `locket` "She holds a small locket."; `reflection` "In the water's reflection, an opening under the bank that cannot be seen from the shore." |
| EV-PH-05 | "A woman by an old tree" | TREE (caption "Old tree"; the canon id is internal) | `cloak` "A stitched pattern on the hem of her cloak."; `date` "The date on the back is years after anyone could have taken it."; `tree` "An ancient tree near the cabin." |

- **Clues** (each has a clues.json card and an evidence record with `kind:"clue"`; facts and text_alternative are placeholder copy):

| id | title | Found |
|---|---|---|
| EV-CL-005 | "Silas's notebook" | the cabin cabinet |
| EV-CL-006 | "An unsent letter" | the clock compartment |
| EV-CL-007 | "A locket and a drawing" | the river cache |
| EV-CL-008 | "A letter Silas never sent to Arthur" | the W19 recess |

- `clues.json` `_note`: remove "EV-CL-004 to 008 still to be added".

### 4.4 Puzzles (`data/puzzles.json`; screen: the existing `symbol_puzzle.gd`)

| id | Slots | answer | symbols (shuffled) | names (captions) | solved_flag | Hints (at 2/4/6 wrong) |
|---|---|---|---|---|---|---|
| EV-PZ-002 "Five Moments" | 5 | ph01, ph02, ph03, ph04, ph05 | ph03, ph05, ph01, ph04, ph02 | "The garden (leaf)", "The fence (fence)", "The rare plant (lens)", "The river stones (wave)", "The old tree (old tree)" | puzzle_pz002_solved | "The backs continue the trail: leaf, fence, lens..." / "The girl grows older from one picture to the next." / "The woman by the tree comes last, though its date cannot be right." |
| EV-PZ-003 "The Clock" | 2 | h9, m15 | h3, h12, h9, h6, m45, m00, m15, m30 | one caption per id: `h3` "Hour hand on 3", `h6` "Hour hand on 6", `h9` "Hour hand on 9", `h12` "Hour hand on 12", `m00` "Minute hand on :00", `m15` "Minute hand on :15", `m30` "Minute hand on :30", `m45` "Minute hand on :45" | puzzle_pz003_solved | "Dusk comes at six. Count three bells on." / "The sketch: the short hand on nine." / "The long hand points at the three: a quarter past." |
| EV-PZ-004 "The River Stones" | 3 | moon, leaf, wave | wave, moon, leaf | "Moon", "Leaf", "Wave" | puzzle_pz004_solved | "Look at the fourth photograph." / "She stands on the first stone: the moon." / "The last is half under water." |
| EV-PZ-005 "The Herbarium" | 5 | clearwort, twinheart, hearthroot, emberveil, lanternlily | (shuffled) | the plant names | puzzle_pz005_solved | "Arthur's list says when each blooms." / "Clearwort is first, at the thaw." / "Lantern lily is last, on the lantern nights." |
| EV-PZ-006-A "The cloak" | 2 | cloak, fabric | cloak, fabric, locket, letter | "The cloak in the fifth photograph", "The torn fabric from the trail", "The locket", "The unsent letter" | puzzle_pz006a_solved | "Look closely at the hem of her cloak in the fifth photograph." / "What did we find on a branch beside the footprints?" / "The cloak first, then the torn fabric." |
| EV-PZ-006-B "The locket" | 2 | locket, girl | locket, girl, fence, notebook | "The locket from the river", "The girl at the river stones", "The mended fence", "Silas's notebook" | puzzle_pz006b_solved | "Who is holding a locket in a photograph?" / "Look at the fourth photograph." / "The locket first, then the girl at the river stones." |
| EV-PZ-006-C "Silas" | 2 | silas_papers, she_lived | silas_papers, she_lived, storm, garden | "Silas's notebook and letters", "The daughter lived on", "The autumn storm", "The first garden" | puzzle_pz006c_solved | "What did Silas keep from Arthur?" / "Read his last letter again, from behind the rose arch." / "Silas's papers first, then what they prove: she lived on." |
| EV-PZ-007 "Five Flowers" | 5 | hearthroot, twinheart, emberveil, clearwort, lanternlily (beds in the fixed order Belonging, Love, Sacrifice, Truth, Promise) | (shuffled) | the plant names | puzzle_pz007_solved | "Arthur's list says what each was planted for." / "Hearthroot: where a household began. Belonging." / "Lantern lily: lit each autumn. Promise." |

- Every entry gets `prompt`, `places` (where each symbol was learned), `accessibility_text`, `solved_text`, and `seen_flags` where relevant.
- `GameData._check_puzzles` constraints apply: answer symbols are in symbols, with no repeats.
- PZ-005 and PZ-007 have different answers, so they are different puzzles.

### 4.5 Cutscenes (`data/cutscenes.json`; registry only)
- CS-004 "A face in the glass" (MQ-006)
- CS-005 "The photograph changes" (MQ-007; AMB-040)
- CS-006 "The hooded woman" (MQ-011)
- CS-007 "Familiar voices" (MQ-011)
- CS-008 "The new promise" (MQ-011)
- CS-009 "Lantern evening" (MQ-011)
- CS-010 "Ending" (MQ-011)

`characters` lists only existing `characters.json` ids (for example `amelia_bennett`, plus the player id used by CS-001..003). The hooded woman gets no characters.json entry: D20 keeps `evelyn_hale` and `hollow_witch` *(internal)* untouched. Every cutscene is played by its phase node with `SceneDialogue.say`. Skipping commits the same outcome, because the flag is written before the first line. CoupleTalk is not used in woodland scenes: its `_spot_beside` raycast is unverified there.

### 4.6 Destinations (`data/destinations.json`)
| id | name | reached_in | world |
|---|---|---|---|
| hale_cabin | Hale Cabin | woodland_W06, hale_cabin_interior | forest |
| creekside | Creekside Path | woodland_W09 | forest |
| woodland_deep | The deep woods | woodland_W12, woodland_W13, woodland_W14, woodland_W15, woodland_W16, woodland_W17, woodland_W18 | forest |
| hidden_garden | Hidden Garden | woodland_W19 | forest |
| ancient_garden | Ancient Garden | woodland_W20 | forest |
| (existing) town_square, home | reuse if present, else add with `reached_in: ["town_square"]` / `["exterior_home"]` | | |

### 4.7 Placeholder text for documents (all reveal-safe; owner to replace)
- **silas_notebook** (`letter` pages):
  1. "Spring. A. and I catalogued the root bloom by the old fence again. The roots curl in the same mark the founders cut on the trail trees."
  2. "The night of the first autumn storm. The river rose over the stones. By morning the child was not in her bed, and her cloak was gone from its hook."
  3. "Arthur walks the trail every evening now. I have stopped asking him not to."
  4. "Someone tends the cabin garden. Not Arthur. Not me."
  5. "If you are reading this, A., I hid what I could not say where the hours are kept. The third bell after dusk." Below it: "[a small clock sketched in the margin: the short hand on nine, the long hand on three]".
- **child_drawing**: "Crayon on thin paper: three stones in a river, a tall tree, a small figure holding a lantern, and a big figure holding her hand."
- **specimen_list**:
  - "Clearwort, blooms at the first thaw, planted for truth spoken plainly."
  - "Twinheart, late spring, for love kept."
  - "Hearthroot, midsummer, planted where a household began."
  - "Emberveil, first frost, for what one gives up for others."
  - "Lantern lily, the lantern nights of late autumn, for a promise kept each year."
  - "All five grew together in the first garden, past the rose arch."
- **EV-CL-008 confession** (`letter`): "Arthur, I found her at the old garden. Or she found me. She asked me not to bring you there, not yet, not until there was a way that would not cost the village. I promised her. I have kept every promise but the one I made to you. — S."

---

## 5. P4 Hale Cabin hub (WP2): EV-MQ-006, 007, 008

**(a) Story beats** (canon STORY_CANON:46-48):
- The key opens the cabin.
- Study, clock, cabinet and the five-photo display.
- The window reflection.
- The photo order puzzle, then the cabinet and the notebook.
- The clock and the unsent letter.
- The old trails open.

PROPOSED where canon is silent: D2, D4, D5, D15, and the cabinet = the chest under the window (the art has no cabinet).

**(b) Content**

*W06 Hale Cabin (woodland; `data/woodland/W06.json`)*
- `"scripts": ["res://scripts/hale_cabin.gd"]`.
- Add spawn `"from_cabin": [715, 675]`, inside walkable polygon 3. The agent verifies it with `WOODLAND_DEBUG=1`.
- Add the exit:
  `{ "id":"W06_to_cabin","to":"","scene":"res://scenes/HaleCabinInterior.tscn","spawn":"from_W06","rect":[685,612,56,30],"requires":"cabin_door_opened","blocked_message":"The door is locked." }`
- `W06_door` keeps its lines. `hale_cabin.gd` overrides it:
  - while EV-MQ-006 is active (or later) and `inventory.trail_cache_key > 0`, its action `cabin:door` writes `cabin_door_opened` and says "The key from the trail cache turns in the lock. The door gives.";
  - before that, it shows "The door is locked.".
- After MQ-006, `hale_cabin.gd` draws a faint lit window in code (a small warm rect over the cabin window) at dusk-tinted moments. This is optional (AMB-010 belongs to WP8).

*Hale cabin interior (new; an `exterior_home.gd` subclass modelled on `scripts/cave_interior.gd`)*
- `scenes/HaleCabinInterior.tscn` is script-only: a Node2D root with `script = res://scripts/hale_cabin_interior.gd`. Do not use `metadata/static_scene`.
- `_init()`:
  ```gdscript
  PICTURE_PATH = "res://assets/cabin/hale_cabin_interior.webp"
  COLLISION_DATA = "res://data/hale_cabin_interior_collision.json"
  IMAGE_SIZE = Vector2(1672, 941)
  SPAWN_DEFAULT = Vector2(755, 840)
  SPAWNS = {"from_W06": Vector2(755, 840)}
  GATE_RECT = Rect2()
  EXITS = [{"rect": Rect2(700, 885, 110, 50), "scene": "res://scenes/woodland/W06.tscn", "spawn": "from_cabin"}]
  HAS_DOOR = false
  MAP_PLACE = "forest_cabin"   # renamed "Hale Cabin" by WP1 (D19)
  SCENE_ID = "hale_cabin_interior"
  ```
- Collision `{"solids":[{"rect":[x,y,w,h]}]}`. Draft rects, taken from CABIN_ART_NOTES and to be tuned in-engine:
  - outer walls: top `[200,0,1300,140]`, left `[0,0,220,941]`, right `[1490,0,182,941]`, bottom-left `[0,905,700,36]`, bottom-right `[810,905,862,36]`
  - fireplace `[300,250,185,110]`
  - bookshelf base `[540,290,150,45]`
  - chest `[815,295,75,40]`
  - table base `[680,540,170,60]`
  - bed `[1295,250,135,125]`
  - partition `[990,30,20,355]`
  - kitchen worktable `[1110,560,370,80]`
  - barrel `[300,850,70,55]`
  - crates `[1110,850,75,60]`

  Furniture bases only. The bed room stays reachable along y 390-415. Rugs are walkable.
- Interactables are appended in `_ready` after `super()`. Each has `pos` at a foot point on open floor, and actions are handled in `_do_action`:

| id | pos | label | action / behaviour |
|---|---|---|---|
| cabin_table | (760, 625) | "Table by the hearth" | `cabin:study`: lines, sets `cabin_study_seen`. In MQ-008, "Read Silas's notebook" opens `HudEvents.item_view_requested("silas_notebook")` and sets `silas_notebook_read` |
| cabin_clock | (615, 360) | "Wall clock" (drawn in code: a 28 px circle with hands, on the wall beside the bookshelf) | MQ-006: sets `cabin_clock_seen` ("Stopped. Someone took the pendulum weight."). MQ-008: emits `HudEvents.puzzle_requested("EV-PZ-003")`. Once solved, "Take what the clock hid" grants `letter_unsent` and `add_clue("EV-CL-006")` |
| cabin_chest | (850, 360) | "Cabinet under the window" | MQ-006: `cabin_cabinet_seen` ("Locked. A small brass keyhole."). With `cabinet_key`: sets `cabinet_opened`, grants `silas_notebook`, `add_clue("EV-CL-005")` |
| cabin_photos | (395, 390) | "Photographs on the mantel" | MQ-006: `discover_evidence` EV-PH-02..05, sets `cabin_photos_taken`, line "Four photographs and one empty frame. Our shed photograph would fit it." MQ-007: emits `puzzle_requested("EV-PZ-002")`. Solved: grants `cabinet_key` ("Behind the last frame, taped to the card: a small brass key.") |
| cabin_window | (835, 360), triggered by `_tick` after `cabin_photos_taken` when the player is within 120 px of it | (auto) | CS-004 placeholder: flag-first `cabin_reflection_seen`, then dialogue |
| cabin_lantern | (440, 400) | "Lantern on the mantel" | MQ-011 step 2: grants `lantern` |
| cabin_board | (760, 625) shares the table | (via connection_board.gd) | MQ-011 step 1 (WP5) |

- **Hook for later phases:** `const PHASE_SCRIPTS := ["res://scripts/connection_board.gd"]`. In `_ready`, each is loaded with `if ResourceLoader.exists(p): add_child(load(p).new(self))`. `_do_action` forwards any action starting with `board:` to that child's `act()`.
- **MQ-008 reward** (in `hale_cabin_interior.gd`, flag-first `silas_hid_rewarded`, granted when EV-MQ-008 completes):
  - sets `woodland_deep_open`, `bridge_route_known` and `storm_date_known`;
  - sets `current_chapter = 3`;
  - notice "Map note: the old trails past the cabin are open."
- **MQ-006 reward** (`cabin_hub_rewarded`): `current_chapter = 2`, `cabin_hub_open`.
- **MQ-007** has no item reward beyond the notebook.

*Dialogue (placeholder, reveal-safe)*
- CS-004:
  - Amelia: "Oliver. Behind you, in the glass."
  - Oliver: "There is no one here."
  - Amelia: "There was. A woman in a hood. She was looking at the photographs."
- Puzzle 002 solved:
  - Amelia: "The same girl in every one, growing up. Then this last one... that date can't be right."
- Notebook:
  - Amelia: "'Where the hours are kept.' The clock, Oliver."
- Letter:
  - Oliver: "'Meet me at the old bridge after the third bell.' He never sent it."

**(c) Placeholder art**
- Interior picture: the delivered `assets/cabin/hale_cabin_interior.webp`.
- W06: unchanged picture.
- Code-drawn: the clock face; a small highlight ring on each interactable while its mission is active (like the trail marks).
- Photos: the delivered `assets/items/photos/ph02..05_front/back.png`, after the visual reveal check.
- Letter: delivered `letter_unsent.png`.
- Notebook: text views. Images of pages 1-3, 6 and 7 are optional after the check; never 4, 5 or 8.
- Icons: generic `icon_inventory.png`.
- The hooded figure in the glass is text only in CS-004. Nothing is drawn.

**(d) Tests**
- `hale_cabin_test.gd` (W06 node, dry_run):
  - the door stays locked before EV-MQ-006 even with the key;
  - it opens with the key while MQ-006 is active;
  - the exit's `last_go_to.scene` is HaleCabinInterior;
  - reload is safe.
- `cabin_interior_test.gd`:
  - loads the real scene; spawn `from_W06` is not inside any solid;
  - every interactable pos is reachable by a straight or grid path from the spawn (grid flood-fill against the solids);
  - every action sets its flag once;
  - puzzle signals are emitted;
  - EV-PH-02..05 are discovered;
  - the clue and item ids are granted;
  - the exit goes back to W06 `from_cabin`.
- `cabin_flow_test.gd` (P4 end to end, the trail_flow pattern):
  - starts from an end-of-Act-I save (flags set directly);
  - W06 → interior;
  - drives the actions and `Puzzle.attempt` with the answers;
  - asserts EV-MQ-006/007/008 complete in order, `active_mission()` == EV-MQ-009 at the end, `woodland_deep_open` and `woodland_passage_open` are open (`Woodland.is_open`), `current_chapter` == 3;
  - reloads mid-way (after the PZ-002 solve, before the cabinet) and checks no double grant;
  - no notice matches the banned words.

**(e) Acceptance**
- `cabin_flow_test` passes.
- All existing woodland, trail and mission tests stay green.
- Windowed: load an end-of-Act-I save, walk W05 → W06, use the door, then do every hotspot in order. Check:
  - Oliver never walks through furniture;
  - the bed room is reachable;
  - the exit returns to W06 at the door;
  - the puzzles work with mouse and keys 1-9;
  - the photo viewer shows PH-02..05 with zoom points;
  - the notebook pages read correctly.

**(f) Risks**
- Hotspot coordinates are approximate (from art notes). Tune them with the debug draw.
- Without a cabinet in the art, the chest stands in for it. Owner to confirm.
- The interior has no occluders; add OCCLUDERS for the partition if Oliver should pass behind it.

---

## 6. P5 Across the River (WP3): EV-MQ-009

**(a) Story beats** (canon :49): the bridge (rod OR repair materials), the river stones (moon, leaf, wave), and the locket, child drawing and specimen list (EV-CL-007). PROPOSED: D8, D9, D12 (miners_tool in W13).

**(b) Content.** Node `scripts/river_crossing.gd`, attached via `"scripts"` in W07, W08, W09 and W13. It is active while EV-MQ-009 is active, and its results stay afterwards.

| Scene | Interactable (id, label) | Behaviour |
|---|---|---|
| W07 Forgotten Well | `W07_rope` "Rope on the well" | grants `rope` once (flag `river_rope_taken`) |
| W08 Forest Fork | `W08_stone` "Flat stone" | grants `stone` once |
| W13 Fisherman's Rest | `W13_crate` "Fishing crate" | grants `fishing_rod` once. WP8 hook: EV-ACT-010 bottle note |
| W13 | `W13_shed` "Lean-to shed" | grants `miners_tool` once (optional; D12) |
| W09 Creekside Path | `W09_footbridge` "Broken footbridge" (code-drawn gap: two brown rects and a dark gap) | with `fishing_rod`: "The plank drifted against the reeds. I hook it back." With `rope`+`stone`: "Rope through the old rings, the stone to weigh it: it will hold." Either sets `creek_bridge_fixed`; items are not consumed. Without them it shows the hint lines |
| W09 | `W09_stones` "Carved river stones" | requires `creek_bridge_fixed`. Emits `puzzle_requested("EV-PZ-004")` |
| W09 | `W09_cache` "Under the bank" (code-drawn dark recess) | after the puzzle is solved: flag-first `river_cache_opened`, grants `locket`, `child_drawing`, `specimen_list`, `add_clue("EV-CL-007")`, `current_chapter = 4` |

- The positions are chosen by the agent on the W07/W08/W09/W13 PNGs, inside walkable polygons, following the P3 practice. Add small walkable pockets only if needed.
- Dialogue (placeholder):
  - Amelia at the stones: "Moon, leaf, wave. She stood right here, in the photograph."
  - At the cache: "A locket. Oliver, this is the one she is holding."

**(c) Placeholder art.**
- Code-drawn: the footbridge gap, the stone glyphs (moon crescent, leaf, wave lines, reusing `symbol_puzzle.draw_symbol` for leaf), the recess.
- Delivered icons: `rope.png`, `stone.png`. Generic icons for the others.

**(d) Tests**
- `river_crossing_test.gd`:
  - each pickup is granted once;
  - the footbridge accepts the rod path and, in a separate state, the rope+stone path;
  - the stones are refused before the bridge is fixed;
  - the cache grants exactly once, including after a simulated crash between the flag and the items.
- `river_flow_test.gd`:
  - from an end-of-P4 state, real W02 → W12 → W13 → W09 scenes;
  - asserts EV-MQ-009 completes and `active_mission()` == EV-MQ-010;
  - asserts `woodland_hidden_trail_open` is now open (missions_started).

**(e) Acceptance**
- The flow test passes.
- Windowed: do both bridge methods on two saves; every spot is reachable; the puzzle is solvable from the PH-04 zoom point alone.

**(f) Risks**
- W09/W13 walkable polygons were checked only by data (`WOODLAND_NETWORK`). Positions need debug-draw checks.

---

## 7. P6 The Living Garden (WP4): EV-MQ-010

**(a) Story beats** (canon :50):
- Five memory plants, each with two ways to get it and no real-time wait.
- The herbarium.
- The bloom order (EV-PZ-005).
- The hidden passage.
- EV-CL-008.
- EV-CHR-010: Amelia notices a bloom.

PROPOSED: D7, D9, the plant names, the plant locations, and the tray method.

**(b) Content.** Node `scripts/living_garden.gd`, attached via `"scripts"` in W12, W14, W15, W17, W18 and W19. Its pickups are inactive until EV-MQ-010 has started, which closes the W12 → W20 gating hole for this content.

| Plant item | Method A: woodland | Method B |
|---|---|---|
| plant_twinheart | W12 Riverside Crossing, `W12_twinheart` "Heart-shaped leaves by the water" | the Community Garden tray |
| plant_hearthroot | W14 Abandoned Shelter, `W14_hearthroot` "Root by the old hearth" (also W14 `W14_machete` "Machete under the camp table", optional, D12) | tray |
| plant_lanternlily | W15 Old Stone Circle, `W15_lanternlily` "Pale lily in the circle" | tray |
| plant_emberveil | W17 Ancient Tree Clearing, `W17_emberveil` "Red veil-flowers at the roots" (reached from W19 via the hidden trail) | tray |
| plant_clearwort | W18 Root-covered Path, `W18_clearwort` "Clear-petalled flower in the roots" | tray |

- **Method B** (`scripts/memory_tray.gd`, added by one guarded line in `community_garden.gd` `_ready`: `if FileAccess.file_exists("res://scripts/memory_tray.gd"): add_child(load(...).new(self))`):
  - an interactable "Cutting tray" placed near the existing workbench (the agent picks a reachable spot);
  - while EV-MQ-010 is active and `specimen_list` is held, each use grants the first missing plant: "Amelia: 'From Arthur's notes I can coax a cutting of this one.'";
  - there is no timer.
  - **Plants are never consumed.** Not by pressing (EV-PZ-005), not by planting (EV-PZ-007), not by anything else. Both puzzles need all five `plant_*` items in the inventory.
  - Setting `memory_plants_done` happens in both nodes (whichever sees five plants first), flag-first.
- **W19 Hidden Garden Entrance:**
  - `W19_herbarium` "Old pressing stand" (code-drawn wooden frame) requires all five plants and emits `puzzle_requested("EV-PZ-005")`.
  - `W19_recess` "Behind the rose arch" appears once the puzzle is solved: flag-first `garden_recess_opened`, `add_clue("EV-CL-008")`, `current_chapter = 5`.
- Dialogue (placeholder):
  - Amelia at the herbarium: "He pressed them in the order they bloom. Thaw to the lantern nights."
  - At the confession: Oliver reads it; Amelia: "He found her. And he kept it from Arthur."
- EV-CHR-010 is optional (WP8).

**(c) Placeholder art.** Code-drawn plant tufts (five colours, a 12 px stem and a petal circle) at each pickup, which vanish once taken. Code-drawn herbarium frame and recess. Generic icons.

**(d) Tests**
- `living_garden_test.gd`:
  - pickups are hidden before MQ-010 is active;
  - each is granted once;
  - `{plants_found}` counts them;
  - the herbarium is refused with fewer than five plants;
  - the recess appears only after the solve;
  - the clue is granted once.
- `memory_tray_test.gd`:
  - the tray grants the missing plants in order;
  - nothing happens without the specimen list or outside MQ-010;
  - mixed methods reach five.
- `garden_flow_test.gd`:
  - from an end-of-P5 state, real scenes W12 → W15 → W14 → W15 → W16 → W18 → W19 → W17 (via the hidden trail) → W19;
  - asserts EV-MQ-010 completes and `active_mission()` == EV-MQ-011.

**(e) Acceptance**
- The flow test passes.
- Windowed: collect plants with both methods; reach W17 only through W19 without the machete; solve the herbarium from the specimen list text alone.

**(f) Risks**
- A 1-line edit in `community_garden.gd`, which is a bespoke tested scene. Run `community_garden_test` and `garden_quest_flow_test`.

---

## 8. P7 Remember Evervale (WP5): EV-MQ-011 steps 1 to 7

**(a) Story beats** (canon :51, :66-75):
- The evidence connections (EV-PZ-006).
- Meeting her at dusk.
- Three tones, all reaching the truth.
- Imitated voices, with no chase and no boss.
- The five flowers (EV-PZ-007).
- A collective pact.

PROPOSED: D10, D13, D14, and the tone choice as three interactables (no dialogue-choice UI exists; `discovery_popup.gd` is a two-button box specific to its own use).

**(b) Content**

*`scripts/connection_board.gd`* (child of the cabin interior via the WP2 `PHASE_SCRIPTS` hook)
- While EV-MQ-011 is active and `evflag_090_truth_understood` is not set, it adds the interactable "Lay out the evidence" at the table.
- Each use opens the first unsolved of `EV-PZ-006-A/B/C`.
- When all three are solved:
  - flag-first `evflag_090_truth_understood`;
  - sets the evidence status `connected` on EV-PH-05, EV-CL-002, EV-CL-007, EV-PH-04, EV-CL-005, EV-CL-006 and EV-CL-008 (if `SaveSystem` has a setter; otherwise skip and note it);
  - Amelia: "The girl in the photographs, the woman by the tree. Oliver, it's the same person. Arthur's daughter. Silas knew she was alive."

*`scripts/finale.gd`* (W20 Ancient Garden; `"scripts": ["res://scripts/finale.gd"]`)
- **Dusk:** when EV-MQ-011 is at step 3 or later, `inventory.lantern > 0`, and `ending_seen` is not set, it adds a full-screen `ColorRect` (dusk tint `Color(0.25,0.2,0.45,0.35)`, like the bedroom NIGHT overlay) on a CanvasLayer below the HUD, plus a small code-drawn lantern glow at the player.
  - Without the lantern: "It will be dark soon. We should bring a light from the cabin."
- **The hooded woman:** a `PlaceholderPerson` (`scripts/placeholder_person.gd`; check its constructor) in dark green, at the dry fountain. The agent picks a pos inside the walkable polygon.
  - First approach: flag-first `finale_met`; CS-006: "You should not have come here at dusk. Go back to the village. Please."
- **Tone** (step 4): three interactables appear around Oliver for this beat only:

| Interactable | Line | Sets |
|---|---|---|
| "Speak gently" | Oliver: "We didn't come to take anything. We came to remember." | `evflag_091_respectful` |
| "Stay wary" | Oliver: "Stay where you are. Tell us who you are first." | `evflag_092_guarded` |
| "Tell her what we found" | Oliver: "Your father's notes are in the cabin. Silas kept them for you." | (open tone) |

  Each one writes `story_choices.finale_tone`, then `finale_tone_chosen`, then removes all three. Shared continuation:
  - She: "Then you know what this garden was for."
  - Amelia: "Five beds. The founders kept them together. We can too."
- **Voices** (step 5, CS-007): on the walk to the beds, a scripted beat.
  - Speaker "A familiar voice", with lines in Amelia's and the Elder's manner from off-screen: "Oliver? Over here. Leave the flowers, come this way."
  - Amelia, beside him: "That isn't me. Stay with me."
  - The player uses "Keep to the path" (an interactable at the bed row) to set `finale_voices_passed`.
  - Nothing is drawn, nothing chases, and nothing can fail.
- **Five beds** (step 6): five code-drawn bed outlines in a row, labelled Belonging, Love, Sacrifice, Truth, Promise. "Plant the flowers" requires all five plant items and emits `puzzle_requested("EV-PZ-007")`.
  - Solved: flag-first `evflag_095_five_flowers`; the beds redraw with coloured blooms.
- **Pact** (step 7, CS-008): "Make the promise".
  - flag-first `evflag_094_new_pact`, then `evflag_093_garden_restored`, `current_chapter = 6`.
  - She: "One keeper was never meant to carry it alone."
  - Amelia: "Then it won't be one. It'll be all of us."
  - Notice: "The village is gathering in the square."

All of finale.gd's text lives in `const` arrays plus `static func all_text()` for the reveal test.

**(c) Placeholder art.** PlaceholderPerson stand-in, the dusk ColorRect, a code-drawn lantern glow, bed outlines and blooms, the tone interactables (text labels only). The W20 picture already exists.

**(d) Tests**
- `connection_board_test.gd`: three puzzles in order; 090 set once; refused outside MQ-011.
- `finale_test.gd` (dry_run W20):
  - no dusk and no figure without the lantern;
  - each tone sets the right flag (three separate states) and all three reach `finale_tone_chosen`;
  - the voices beat cannot soft-lock;
  - EV-PZ-007 sets 095; the pact sets 094 and 093;
  - a reload in the middle of each beat resumes it.
- `finale_flow_test.gd`:
  - from an end-of-P6 state, real HaleCabinInterior → W06 → W05 → W15 (passage) → W16 → W18 → W19 → W20;
  - asserts steps 1-7 complete and the active step becomes step 8;
  - no notice or line matches the banned words.

**(e) Acceptance**
- The flow test passes.
- Windowed: do all three tones on three saves; the tint and the figure appear only with the lantern; the beds are reachable.

**(f) Risks**
- Interactables drawn at runtime must sit inside the W20 walkable polygons.
- The tone interactables are a stopgap for a dialogue-choice UI (a later owner decision).

---

## 9. P8 Ending, credits and postgame (WP6): EV-MQ-011 steps 8 and 9, then postgame (PROPOSED as a whole; D18)

**(a) Beats:**
- The village gathers for lantern evening.
- The ending image at the cottage (canon :71-73).
- The credits.
- Postgame:
  - the cave mouth opens;
  - residents remember her at different speeds;
  - festival talk.

**(b) Content**
- **`scripts/lantern_evening.gd`** (Town Square; one guarded line in `town_square.gd` `_ready`)
  - Active when `evflag_094_new_pact` is set and `lantern_evening_done` is not.
  - Night tint, plus code-drawn lanterns (warm circles) at the house doors.
  - The existing town people stay.
  - A PlaceholderPerson for the hooded woman, hood down, at the square edge.
  - Arriving plays CS-009:
    - Elder Ashby: "Lanterns at every door this autumn, and the names said out loud. The way it used to be."
    - Rose: "I know your face. I can't think from where... I will, though."
    - Amelia: "She's home."
  - Then flag `lantern_evening_done`.
- **`scripts/ending_sequence.gd`** (ExteriorHome; one guarded line in `exterior_home.gd` `_ready`: `if SCENE_ID == "exterior_home" and SaveSystem.state.world_state.get("lantern_evening_done", false) and not SaveSystem.state.world_state.get("ending_seen", false): add_child(load("res://scripts/ending_sequence.gd").new(self))`)
  - `scripted = true`.
  - CS-010 lines:
    - "Evening at the cottage. Amelia sets a flower beside Oliver."
    - "Under the old tree by the lane, Arthur's daughter sits with her hood down."
    - "Behind her, for a moment, something tall stands among the trunks. When Oliver looks again, there is only the tree."
    - Final line, canon: "Some things are forgotten because they are gone. Others are forgotten because they are waiting."
  - A code-drawn silhouette: a tall dark rect fading out over 1.5 s.
  - Then flag-first `ending_seen` and `game_completed`, `MissionTracker.update()` (EV-MQ-011 completes, so `woodland_hollow_open` opens), save.
  - Then `Engine.set_meta("evervale_open_panel", "credits")` and `change_scene_to_file("res://scenes/StartScreen.tscn")`.
- **`scripts/start_screen.gd`:** in `_ready`, if `Engine.has_meta("evervale_open_panel")`, open that panel through the existing panel dispatch (the `"credits"` branch at about line 1095 calls `PANELS.credits_page`), then `Engine.remove_meta(...)`.
- **`data/credits.json`:** placeholder roles ("Story and direction: (owner)", "Art: (add names)", "Townsperson sprites: licensed", "Engine: Godot"). The owner fills them in.
- **Postgame**
  - W21: add the exit `{ "id":"W21_to_cave","to":"","scene":"res://scenes/CaveInterior.tscn","spawn":"from_W21","rect":[...mouth...],"requires":"woodland_hollow_open","blocked_message":"It will not open." }` and spawn `from_cave`. The `W21_mouth` `lines_open` becomes "Cool air breathes out of the cave."
  - `cave_interior.gd`: add `SPAWNS.from_W21 = Vector2(1070, 858)`. Re-point the forest-way exit to `res://scenes/woodland/W21.tscn` spawn `from_cave`. The Forest.tscn/CaveEntrance island stays unreachable, as it is today. **Check `cave_interior_art_test` / `cave_modular_test` assertions on that exit first. If a test asserts CaveEntrance, add a second exit instead.**
  - `people.json` `lines_when` on `flag:evflag_094_new_pact` for Henry, Rose and the Elder, about the coming lantern festival and "a woman at the old garden I feel I should know". Data only.

**(c) Placeholder art.** Night tints (ColorRect), code-drawn lanterns and the silhouette, PlaceholderPerson figures. The existing cottage and town art.

**(d) Tests**
- `lantern_evening_test.gd`: the sequence runs once; the flag is set; nothing runs before the pact.
- `ending_test.gd`:
  - the ending runs only with the right flags;
  - it sets `ending_seen`, `game_completed`, and EV-MQ-011 completed;
  - `Woodland.is_open("woodland_hollow_open")`;
  - the meta is set and the scene change requested (catch with a dry-run flag on the node);
  - `active_mission()` == "".
- `postgame_test.gd`: the W21 exit leads to CaveInterior `from_W21` and back; the cave tests stay green.

**(e) Acceptance**
- Windowed: from the pact, walk to the town square, then home; watch the ending; the title screen opens on the Credits panel; Continue loads a postgame save with no objective shown and W21 open.

**(f) Risks**
- The hook in `exterior_home.gd` touches the base class. Its guard must test `SCENE_ID` first. Run the full exterior and home test set.

---

## 10. Fixes in P0-P3 needed to connect the phases (done inside WP0 and WP1, nothing else)
- The W03/W04/W05 `"scripts"` key replaces the hard-coded hook (WP0).
- `locations.json` (WP1):
  - `forest_cabin` becomes "Hale Cabin" with `scene` and `unlock_when` (D19);
  - `hollow_cave` becomes "Old Cave" (D17).
- W21 name and label (D17, WP1).
- `missions.json` `_note`: describe the real chain, M01..M03, EV-MQ-002..011 (WP1).
- `hud.json` chapters (WP1): `"2":"The Cabin on the Map","3":"What Silas Hid","4":"Across the River","5":"The Living Garden","6":"Remember Evervale"`. All placeholders.
- Not touched:
  - the opening reconciliation;
  - Evelyn;
  - the retired items;
  - side quests S01-S06, which stay inert stubs (category side never runs);
  - the four known test failures.

---

## 11. Optional (WP8, not on the critical path; canon: no main quest depends on them)
- EV-AMB-010: a distant lantern seen from W06 at the north trail after MQ-006 (a code-drawn glow and one line).
- EV-AMB-030: a familiar voice at W18 in Act III (lines only, leave safely).
- EV-AMB-040: covered by CS-005.
- EV-CHR-010: Amelia notices a bloom when a memory plant is carried home after EV-CL-004.
- EV-ACT-010: a bottle note at the W13 crate.
- EV-ACT-030: cabin rain shelter, lines only.
- The Coco bond 0-100 is deferred. It would be the first change needing `SAVE_VERSION` 4, and it is not in scope.
- `scene_walkers.gd:42` freed-instance guard.

---

## 12. Whole-game end-to-end test (WP7): `tests/whole_game_test.gd`
Shape: the standalone `extends SceneTree` pattern, on `user://evervale_test_save.json`, with "ALL CHECKS PASSED" or a nonzero exit.

1. **Act I by shortcut.** Act I flows already have their own tests (garden_quest_flow, shed_quest_flow, name_mission, trail_flow).
   - From `new_game_state()`, set `completed_missions = [M01, M02, M03, EV-MQ-002, EV-MQ-003, EV-MQ-004, EV-MQ-005]` and the Act I flags.
   - Set `inventory.trail_cache_key = 1` and clues EV-CL-001..004, EV-PH-01.
   - Assert `active_mission() == "EV-MQ-006"`.
   - Also run one assertion with the real `trail_signs.grant_reward()` path so the hand-off is not only faked.
2. **P4** on real scenes: W06 (door action, exit) → HaleCabinInterior (actions, `Puzzle.attempt` with the data answers) → assert EV-MQ-006/007/008 complete in that order, `Woodland.is_open("woodland_deep_open")` and `("woodland_passage_open")`.
3. **P5:** W07 rope, W08 stone, W09 bridge (rope path), stones, cache → assert EV-MQ-009 complete and `Woodland.is_open("woodland_hidden_trail_open")`.
4. **P6:** three plants in the woods and two from the tray (CommunityGarden scene), the herbarium, the recess → EV-MQ-010 complete.
5. **P7:** the cabin board (three puzzles), the lantern, W20: met, tone "guarded", voices, EV-PZ-007, pact → assert 090, 092, 093, 094, 095 and not 091.
6. **P8:** TownSquare lantern evening → ExteriorHome ending (dry-run scene change) → assert EV-MQ-011 complete, `ending_seen`, `game_completed`, `woodland_hollow_open`, `active_mission() == ""`, credits meta set.
7. **At every phase boundary:**
   - save, reload (`SaveSystem.load_game()`), re-enter the scene, and assert no item count or clue was granted twice;
   - every MissionTracker notice and every SceneDialogue line captured so far passes the banned-word regex;
   - `current_chapter` matches 2 to 6.
8. **Reachability guard.** Using `Woodland.graph()` plus `is_open`, assert that each phase's scenes are reachable from W01 in the state where that phase starts: W06 at P4, W09/W13/W07/W08 at P5, W12/W14/W15/W18/W19/W17 at P6, W20 at P7.

Run: `<runner> --headless --path . -s res://tests/whole_game_test.gd`, using the runner path in TECHNICAL_BASELINE once it is filled in. It is `Godot_v4.7.2-stable_win64_console.exe` under WinGet Packages.

**Windowed playtest (manual, after WP7):**
- Run `tests/tools/act1_end_save.gd` (D21; it backs up the owner's save first).
- Launch the game windowed with `WOODLAND_DEBUG=1` for the first pass and without it for the second.
- Play P4 to the credits using only mouse and keyboard.
- Record any spot that cannot be reached, any furniture walk-through, wrong occlusion, or unreadable placeholder.
- Restore the owner's save afterwards.

---

## 13. Risks and unverified items
- **Not seen by anyone:**
  - the PH-02..05 fronts;
  - notebook pages 1-3, 6 and 7;
  - the cabin interior art at the pixel level.

  Packages must view them before wiring.
- All interactable positions in the W07-W20 scenes are proposals. Their walkable polygons have only been checked by data.
- `PlaceholderPerson`'s constructor and whether `SaveSystem` has a setter for evidence status are unverified. Check them before WP5.
- The hooks in the bespoke scenes `community_garden.gd`, `town_square.gd` and `exterior_home.gd` are one guarded line each, but those scenes have large test suites. Run them all.
- The gating hole: once `woodland_deep_open` is set, W12 → W20 is walkable during P5. This plan keeps phase content inactive until its mission starts, rather than adding walls. The owner may prefer story blockers.
- The `"scripts"` key changes how P3's node is attached. `trail_flow_test` is the guard.
- No windowed run has been made of anything in this plan. Visual quality stays unverified until the manual playtest.
