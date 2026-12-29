# P8 contract: lantern evening, the ending, credits and the postgame (EV-MQ-011 steps 8 and 9)

Written after the build, from the code and data. Source: `docs/FULL_GAME_BUILD_PLAN.md` section 9, where the whole phase is a proposal (D18): the canon gives only a "postgame festival". Work package WP6.

| Part | Script | When | Leaves behind |
|---|---|---|---|
| Lantern evening, Town square | `scripts/lantern_evening.gd` | from `evflag_094_new_pact` until `ending_seen`; the talk (CS-016) once | `lantern_evening_done` |
| The ending, cottage front | `scripts/ending_sequence.gd` | after lantern evening, once (CS-017) | `ending_seen`, `game_completed`, EV-MQ-011 complete |
| Credits | `scripts/start_screen.gd` | the ending sets the Engine meta `evervale_open_panel` to "credits" | the title screen opens on that page, once |
| The cave mouth, W21 | `scripts/cave_mouth.gd` | `woodland_hollow_open` (EV-MQ-011 done) | `W21_hollow_mouth` becomes "Enter the cave": `CaveInterior.tscn`, spawn `from_entrance` |
| Remembering | `data/people.json` | after `ending_seen` | one-time `festival_*` and `remembers_*` talks for Rose, Henry and Elder Ashby |

After the ending there is no objective and the game goes on from Continue.

## Files
The three scripts above; one guarded hook line each in `scripts/town_square.gd` and `scripts/exterior_home.gd`; the credits hook in `scripts/start_screen.gd`; `data/woodland/W21.json` (`"scripts"`, `requires`, `lines_open`); `data/credits.json` (one line); `data/people.json`.

## Rules
No `class_name` (scripts are loaded by path), no new image files, `SAVE_VERSION` stays 3, everything in `world_state`, data in JSON. A one-off writes its flag together with what it gives and checks it first; anything an interrupted save lacks is given again on the next visit. Nothing is timed, missable or used up. All words are placeholders until the owner replaces them, and every line passes `tests/reveal_rule_test.gd`.

## As built
- The ending can be left half-way: nothing is written until it is over, so it plays again from the start.
- The cave mouth is an action, not an exit, so the woodland's map of ways is unchanged.
- Drawn in code: the lanterns, the daughter, the tall shape under the tree.
- `ending_sequence.dry_run` is for tests: the title screen is asked for (`requested`) but not opened.
- **Tests:** `lantern_evening_test`, `ending_test`, `postgame_test`, `whole_game_test`.
- **Open:** the cave leaves by its own exit, not back to W21. `data/credits.json` still says "(add names)".
- **Unverified (manual):** the pace and mood of the ending; the way back out of the cave was only tested headless.
