# P3 contract: EV-MQ-005 Signs on the Trail and the puzzle EV-PZ-001

Sources: `docs/STORY_CANON.md` (reveal order), `docs/P2_CONTRACT.md`, `docs/P1_CONTRACT.md`, `docs/WOODLAND_CONTRACT.md` + `docs/WOODLAND_NETWORK.md` (the Woodland scenes W01..W21 exist),
`CLAUDE.md`. Document gate/outcome: *needs EV-CL-001..003; inspect three tree symbols in any order, infer LEAF > FENCE > LENS (EV-PZ-001); trail cache; EV-IT-021 Trail Cache Key, partial
cabin map; north trail and cabin route unlock.*

## Where it happens (Woodland scenes)
The "route" to the Hale cabin runs west to east: **W03 Western Trail -> W04 Fallen Tree Crossing -> W05 Mossy Clearing -> W06 Hale Cabin**. One carved tree symbol on a real tree beside the visible path in each of
W03 (**LEAF**), W04 (**FENCE**), W05 (**LENS**), in that walking order (so the order along the route IS the puzzle answer: LEAF > FENCE > LENS). The same marker as the folded paper (EV-CL-002/003) is the style: a simple carved
glyph (placeholder drawn in code: leaf outline, fence of three posts, lens/eye shape). The **trail cache** is a hollow in the roots at the edge of W05 (place beside the path, reachable), locked by the symbol puzzle.
Positions: author views the PNGs `assets/environments/woodland/W03-*.png`, `W04-*`, `W05-*` and the data `data/woodland/W03.json`, `W04.json`, `W05.json`; every spot must lie inside the walkable polygons or at its edge within interaction range (inspect the existing interactable convention; they carry `pos`).

## Mission `EV-MQ-005` "Signs on the Trail" (main, appended after EV-MQ-004 in data/missions.json)
availability: `mission_complete:EV-MQ-004`, `clue:EV-CL-001`, `clue:EV-CL-002`, `clue:EV-CL-003`. Objective steps (title / until):
1. "Find the carved marks along the trail" until all of `flag:trail_symbol_leaf_seen`, `flag:trail_symbol_fence_seen`, `flag:trail_symbol_lens_seen` (any order; destination `woodland_w03` if a destination can be expressed, else `forest`; the objective text may use `{symbols_seen}` of 3, add the placeholder to `MissionTracker._fill`).
2. "Open the trail cache" until `flag:puzzle_pz001_solved` (the cache is in the Mossy Clearing; solve the lock by putting the three marks in the order of the trail).
3. "Take what the cache holds" until `flag:trail_cache_opened` (set when the player takes the contents after solving).
Completion conditions: the three symbol flags, `flag:puzzle_pz001_solved`, `flag:trail_cache_opened`.
Completion outcome (once, flag-first `trail_signs_rewarded`): item `trail_cache_key` (EV-IT-021 "Trail Cache Key"), item `cabin_map_partial` ("Partial cabin map", viewer image placeholder reuse an existing letter/map image), flags
`north_trail_open` and `cabin_route_known`, Amelia affinity +5, notices "Added to your inventory: ..." then "Map note: the cabin route is marked" (text only; **no gating of W05 to W06**: no invisible walls are added; the Hale Cabin stays reachable), the mission's own "Completed" notice comes from MissionTracker.
No timed/missable parts; everything re-inspectable; completes exactly once; reload-safe.

## Puzzle base (shared system, built here)
`scripts/puzzle.gd` (no `class_name`, plain script loaded by path): a small reusable state machine saved in `SaveSystem.state.world_state["puzzles"][id] = {solved: bool, attempts: int, hints: int, state: [..]}`:
`solved(id)`, `attempt(id, answer: Array) -> {"ok": bool, "correct_positions": int}`, `hint_level(id)` (hint shown after N=2 wrong attempts, next at 4, 6: hint 0 "look at where each mark is on the trail" / hint 1 reveals the first mark / hint 2 reveals the second),
`soft_reset(id)` (clears the arrangement, keeps solved/hints), `reveal_alternative(id)` (accessibility: a text list of where each mark was found and the order the player walked them; this never solves it by itself, the player still arranges the marks).
Wrong input is harmless (no penalty, no lost items). Solved puzzles stay solved; re-opening shows the solved state. Definition data lives in `data/puzzles.json` (`{"puzzles": [{id, title, answer: [..symbol ids], symbols: [..], hints: [..], accessibility_text}]}`), validated in `GameData.validate` when present.
Screen: `scripts/ui/symbol_puzzle.gd` (Control, opened through a new HudEvents signal `puzzle_requested(puzzle_id)` handled in `scripts/ui/main_hud.gd` and set `HudEvents.screen_open` like the other screens): three slots, three symbol buttons drawn in code (placeholder; art later), pick a symbol -> next free slot, click a filled slot to clear, a Try button (Enter), Reset button, Hint line, a text-alternative panel button, keyboard: 1/2/3 choose a symbol, Backspace clears the last, Enter tries, Esc closes; mouse click works too. Feedback: correct positions count ("2 of 3 in place") and a quiet sound-less flash; solved => closes and the cache opens.

## Names (use exactly)
Flags: `trail_symbol_leaf_seen`, `trail_symbol_fence_seen`, `trail_symbol_lens_seen`, `puzzle_pz001_solved`, `trail_cache_opened`, `trail_signs_rewarded`, `north_trail_open`, `cabin_route_known`.
Items (data/items.json): `trail_cache_key`, `cabin_map_partial`. Puzzle id: `EV-PZ-001`. Symbol ids: `leaf`, `fence`, `lens`. Files: `data/puzzles.json`, `scripts/puzzle.gd`, `scripts/ui/symbol_puzzle.gd`, `scripts/trail_signs.gd`.

## Ownership (no other edits)
| Part | Owns |
|---|---|
| A Mission and items | `data/missions.json` (EV-MQ-005 only), `data/items.json` (two items), `data/destinations.json`, `scripts/mission_tracker.gd` (`{symbols_seen}` counter only), `scripts/game_data.gd` (puzzles.json validation), `tests/name_mission_test.gd`-style new `tests/trail_mission_test.gd` |
| B Puzzle base and screen | `scripts/puzzle.gd`, `data/puzzles.json`, `scripts/ui/symbol_puzzle.gd`, `scripts/ui/hud_events.gd` (add the signal only), `scripts/ui/main_hud.gd` (puzzle screen wiring only), `tests/puzzle_test.gd`, `tests/symbol_puzzle_test.gd` |
| C Trail integration | `scripts/trail_signs.gd` (the node: three trees, the cache, symbol drawing, reward, gating by mission), the interactable entries it needs in `data/woodland/W03.json`, `W04.json`, `W05.json`, one hook in `scripts/woodland_scene.gd` (attach `trail_signs.gd` when `woodland_id` is W03/W04/W05), `tests/trail_signs_test.gd` |

## Rules
No `class_name`, no new image files (placeholders drawn in code, reuse existing images), no `--import` (not needed), no edits outside ownership, keep all existing tests green (woodland tests, mission tests, flow tests), every one-shot writes its flag before rewards and checks it first, everything in `world_state`, data in JSON, nothing named Mara and no reveals ("the daughter", "the hooded woman" only if at all), tone: quiet, uncanny, warm. The marks are inspectable before the mission is active (Oliver notes them without setting flags if the mission is not on: no, simply keep them inactive until `EV-MQ-005` is the active mission so no flags are set early), and stay inspectable (re-view lines) afterwards.

## As built
Implemented as contracted; deviations and facts the running project settled:
- **Mission (EV-MQ-005):** appended after EV-MQ-004 in `data/missions.json`. A step takes one `until`, so the three marks are three sequential steps with identical text; the objective shows `(n of 3 found)` via `{symbols_seen}` in `MissionTracker._fill`. Then `flag:puzzle_pz001_solved`, then `flag:trail_cache_opened`. The completion reward is not in the mission data: `scripts/trail_signs.gd` grants it.
- **Items:** `trail_cache_key` carries its EV-IT-021 id in a `doc_id` field (items have no id field). Art is placeholder: the partial cabin map reuses `letter_arthur.webp`, the key uses the generic inventory icon.
- **Puzzle base:** `scripts/puzzle.gd` (static functions, state in `world_state["puzzles"][id]`), `data/puzzles.json` (extra fields `solved_flag`, `prompt`, `names`, `places`), `scripts/ui/symbol_puzzle.gd` (also a static `draw_symbol(canvas, symbol_id, rect, color)`), `HudEvents.puzzle_requested(id)`, `main_hud.puzzle_screen`. Hints at 2/4/6 wrong attempts; an answer with empty slots is not counted; duplicate symbols are refused. `GameData` validates `puzzles.json` only when present.
- **Trail node:** `scripts/trail_signs.gd` is attached by a hook in `scripts/woodland_scene.gd` for W03/W04/W05. It removes the four interactables until EV-MQ-005 is the active mission (so no flag is set early) and keeps them afterwards. The mark flags are written by each entry's own `flag` key; the cache has its own action `trail:cache`. The reward is flag-first (`trail_cache_opened`, then `trail_signs_rewarded`) and a reward missed by a crash is granted once on the next visit. W05 to W06 is not gated and no blockers were added.
- **Data:** `W03_trail_leaf`, `W04_trail_fence`, `W05_trail_lens`, `W05_trail_cache` in `data/woodland/`; three small walkable pockets were added in W03 and W05 so every spot is reachable. Glyphs are drawn in code (trail_signs.gd keeps a local fallback drawer).
- **Tests:** `trail_mission_test`, `puzzle_test`, `symbol_puzzle_test`, `trail_signs_test`, and the end-to-end `trail_flow_test` (one save, real W03/W04/W05 scenes). The integrator found no glue bugs and edited no part files.
- **Unverified (manual):** how the marks, cache and walkable pockets look on the art (run with `WOODLAND_DEBUG=1`, activate EV-MQ-005, walk W03 to W05); the look of the drawn symbols and the puzzle panel; the real puzzle screen driven by mouse/keyboard inside a running scene (tests drive `puzzle.gd` and the signal, not the HUD screen end to end).
