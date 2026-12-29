# P7 contract: Remember Evervale (EV-MQ-011 steps 1 to 7), EV-PZ-006 and EV-PZ-007

Written after the build, from the code and data. Sources: `docs/FULL_GAME_BUILD_PLAN.md` section 8, `docs/STORY_CANON.md`. Work package WP5. The daughter is never named in the game, and her titles in the canon never appear.

## Where it happens
**The cabin table:** `scripts/connection_board.gd` borrows `cabin_table` (action `board:lay`) until the truth is understood. **The mantel:** the `lantern`, once it is. **W20 at dusk:** `scripts/finale.gd`. Nothing is added to W20 before EV-MQ-011 is on.

| Step | Ends with | How |
|---|---|---|
| Put it all together | `evflag_090_truth_understood` | EV-PZ-006-A cloak + fabric, -B locket + girl, -C Silas's papers + she lived; seven evidence records become "connected" |
| Take a light | item `lantern` | `cabin_mantel` |
| Go to the old garden at dusk | `finale_met` | `finale_woman` at (694, 430) |
| Speak to the hooded woman | `finale_tone_chosen` | `finale_gentle`, `finale_wary` or `finale_open` |
| Stay together | `finale_voices_passed` | the voices within 60 px of (876, 565), then `finale_path` |
| Restore the five beds | `evflag_095_five_flowers` | `finale_beds`, EV-PZ-007: hearthroot, twinheart, emberveil, clearwort, lantern lily |
| Make the promise | `evflag_094_new_pact` | `finale_promise` |

`story_choices.finale_tone` is "respectful" (also sets `evflag_091_respectful`), "guarded" (`evflag_092_guarded`) or "open" (no flag). `evflag_093_garden_restored` is set together with the promise. No choice closes anything off. The mission is chapter 6.

## Files
`scripts/connection_board.gd` (through `PHASE_SCRIPTS` of the cabin), `scripts/finale.gd` (the `"scripts"` key of `data/woodland/W20.json`).

## Rules
No `class_name` (scripts are loaded by path), no new image files, `SAVE_VERSION` stays 3, everything in `world_state`, data in JSON. A one-off writes its flag together with what it gives and checks it first; anything an interrupted save lacks is given again on the next visit. Nothing is timed, missable or used up. All words are placeholders until the owner replaces them, and every line passes `tests/reveal_rule_test.gd`. Nothing chases and nothing can fail. What is in the garden follows the flags alone (`phase()`), so a save made in the middle goes on from there.

## As built
- The dusk is a `CanvasModulate` named `NightTint`, not the plan's ColorRect: the dialogue close-ups look for that name, and are dusky too.
- The three tones are three places to stand, with their words drawn above them, because conversations have no list of replies (only the discovery pop-up has choice buttons).
- Drawn in code: the hooded woman (`PlaceholderPerson`), the light round Oliver, the beds and the flowers. The planted beds stay after the ending.
- **Test edited outside the package:** `tests/cabin_interior_test.gd` removes the real board before it tries its stand-in.
- **Tests:** `connection_board_test`, `finale_test`, `finale_flow_test`, `whole_game_test` (the wary tone; the others are in `finale_test`).
- **Unverified (manual):** the look of the dusk, the figure and the beds; whether the three places to stand are understood as three ways to speak.
