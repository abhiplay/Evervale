# P2 contract: EV-MQ-004 A Name from the Past

Sources: `docs/STORY_CANON.md` (reveal order!), `docs/P1_CONTRACT.md` (conventions, evidence system), `docs/GARDEN_QUEST.md`, `CLAUDE.md`.
Document gate/outcome: *speak to the elder; two resident favours OR read the journal and ask one designated resident; inspect the village
noticeboard; contradictory resident memories, first memory-lapse flag, northern trail rumour and Arthur cabin lead (two acquisition paths).*

## Reveal rules (binding)
Player-facing text says "the Hales", "Arthur", "the daughter" / "the little girl", "the hooded woman". It never says Mara, never says the daughter is
the Witch, never says the Hollow or the Unremembered exist as fact (rumours may whisper "the old woods keep things", marked superstition).
Memory lapses are subtle and eerie, never explained: a resident loses a name mid-sentence, frowns, moves on. Residents disagree (Act I: "the Hales
existed, residents disagree, someone has been near the woods"). No combat, no villain. Existing `evelyn_hale` (florist) is NOT touched.

## Mission `EV-MQ-004` "A Name from the Past" (data/missions.json, main, appended after EV-MQ-003)
availability: `mission_complete:EV-MQ-003`. Steps (title / until):
1. "Ask the elder about the Hales" `flag:elder_spoken` (dest `town_square`). The elder, **Elder Ashby** (id `elder_ashby`), sits on the bench by the fountain area of the
   Town Square (pos chosen on open floor, y-sorted figure like other people). Her talk (first time) ends with: names matter in Evervale; before she says more
   about the Hales she asks for proof Oliver is a neighbour: *either* do two small favours for residents *or* show he has already read Arthur's wife's
   journal and ask Rose about the Hale garden. She never refuses; she points at both paths.
2. "Learn what the village remembers" `flag:hale_path_done` — set by EITHER path (idempotent, first wins):
   - Path A, favours (data/favours.json, two of three): e.g. Henry (cafe) asks Oliver to carry a message to Rose; Rose asks him to find who the lost-cat poster belongs to (ask the Townswoman); the Townsman asks him to check the square's lamp. Define 3 favours `fav_message`, `fav_poster`, `fav_lamp`, each completable only by talking to / inspecting things in
     Town Square, Cafe, Florist or Bookstore (existing scenes/people), each sets `favour_<id>_done` and +5 trust via `SaveSystem.add_affinity(person, 5)`;
     `favours_done` counter = number of done favours; two done sets `hale_path_done`. Third stays available (optional) and gives a small reward line.
   - Path B, journal: needs `flag:shed_journal_read`; talking to **Rose** (designated resident) in the Town Square while the mission is on gives the
     "Hale garden" conversation and sets `hale_path_done` (and `rose_hale_told`).
3. "Hear what the residents remember" `flag:memories_heard` — three residents each have a Hale memory conversation once the mission is on and `elder_spoken`:
   Henry: "The Hales? Before my time. Left in a hurry, the story goes." Rose: remembers Arthur the botanist and "his wife's garden" and "the little girl with the
   bow" (contradicting Henry's "no children, I think"); the Townsman: insists there was never a daughter, and **loses the thought mid-sentence (first memory lapse:
   flag `memory_lapse_seen`)**. Each sets `memory_<who>_heard` (henry, rose, townsman); `memories_heard` set when any two are heard (contradiction needs two voices);
   `memory_lapse_seen` is set by the Townsman's conversation (the one with the lapse) and is required for completion, so the Townsman must always be heard.
4. "Look at the village noticeboard" `flag:board_read` (the existing noticeboard in `scripts/town_square.gd`, id `noticeboard`): while the mission is on it
   shows a rumour board (data/rumours.json, 4 rumours each tagged `fact` / `uncertain` / `superstition`, the player sees the tag as a small label, e.g. "(a fact)",
   "(only a rumour)", "(a tale)"); one rumour is the **northern trail rumour**: lantern light and footsteps seen on the trail north of the old fence, and a cabin
   "Arthur kept up there". Reading sets `board_read`. Outside the mission the board keeps its old two lines.
5. "Learn where Arthur's cabin was" `flag:cabin_lead_known` — **two acquisition paths**, first wins, both idempotent: (a) the elder, once `hale_path_done`, gives the
   lead (a second talk, sets `elder_cabin_told`); (b) the board rumour read together with Rose after her Hale talk (`rose_hale_told` and `board_read`) lets
   Oliver put it together himself (Oliver line when the second of the two happens; sets `cabin_lead_known`). Either route sets `cabin_lead_known` and the notice
   "Map note: Arthur Hale's cabin, north of the old fence" (text only; no map marker or map change in P2: the north trail is P3).
Completion conditions: `flag:elder_spoken`, `flag:hale_path_done`, `flag:memories_heard`, `flag:memory_lapse_seen`, `flag:board_read`, `flag:cabin_lead_known`.
Steps are shown in order but every beat may happen in any order once the mission is on (the tracker shows the first unfinished step). Nothing is timed or
missable. Completion reward (once, flag-first): +10 `add_affinity("amelia_bennett", 10)`, notice "Completed: A Name from the Past", no clue is added in P2 (EV-CL-005 is the Silas notebook, later). World flag `northern_trail_rumour` is set when the board is read (P3 uses it, with `cabin_lead_known`).
Quest-needed counters (objective text placeholders in `MissionTracker._fill`): `{favours_done}` (of 2), `{memories_heard}` (of 2).

## Names (use exactly)
Flags: `elder_spoken`, `hale_path_done`, `favour_fav_message_done`, `favour_fav_poster_done`, `favour_fav_lamp_done`, `rose_hale_told`, `memory_henry_heard`,
`memory_rose_heard`, `memory_townsman_heard`, `memories_heard`, `memory_lapse_seen`, `board_read`, `northern_trail_rumour`, `elder_cabin_told`, `cabin_lead_known`,
`name_from_past_rewarded`. People ids: `elder_ashby`, `rose_west`, `henry_collins`, `townsman_business`. Files: `data/favours.json`, `data/rumours.json`.

## Ownership (no other edits)
| Part | Owns |
|---|---|
| A Mission and tracker | `data/missions.json`, `data/destinations.json`, `scripts/mission_tracker.gd` (`_fill` counters only), `scripts/game_data.gd` (validate favours/rumours files exist and are well-formed), new `tests/name_mission_test.gd`, `tests/mission_tracker_test.gd` (follow the new mission), `scripts/name_from_past.gd` (the completion reward node: grants once, flag-first, when EV-MQ-004 completes; part C adds its hook line) |
| B People, elder, favours, memories | `data/people.json`, `data/favours.json`, `scripts/scene_people.gd` (extend only for: conditions on `lines` sets by flag/mission, a `lines_when` list of {if, lines, flag, notice}), `scripts/favours.gd` (node attached by a hook in `scripts/cafe.gd`/`scripts/town_square.gd`... see below), new `tests/favours_test.gd`, `tests/elder_people_test.gd` |
| C Noticeboard, rumours, cabin lead | `data/rumours.json`, `scripts/rumour_board.gd`, the noticeboard entry and one hook line (for A's and B's nodes) in `scripts/town_square.gd`, new `tests/rumour_board_test.gd` |

Hook lines in `scripts/town_square.gd` belong to part C and are added as: `add_child(load("res://scripts/favours.gd").new())`, `add_child(load("res://scripts/name_from_past.gd").new())`,
`add_child(load("res://scripts/rumour_board.gd").new())` (the same pattern as `henry_shed_pin.gd`). Favours that need another scene (Cafe/Florist) are done through
`data/people.json` `lines_when` entries (no scene-script edits): B owns that data. Each node script must tolerate being absent in other scenes and be a no-op until
EV-MQ-004 is active (`MissionTracker.active_mission() == "EV-MQ-004"`).

## Rules
No `class_name`, no new image files (draw placeholders in code / reuse existing sprites: pick Elder Ashby's sprite from `assets/characters/npcs/` — an older-looking
one, look at the files — note the choice in the report), no `--import`, no edits outside ownership, keep all existing tests green, every one-shot writes its flag before
rewards and checks it first, everything in `world_state`, data in JSON, new tests are standalone `extends SceneTree` (load classes at run time, autoloads via `root.get_node`).
Skipped/reloaded dialogue never repeats a reward. Text is warm, short, original; no theories, no Mara.
