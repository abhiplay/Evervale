# Evervale build phases P0 to P8 (guide)

Compiled 2026-12-18 from `docs/STORY_CANON.md`, `docs/DESIGN_DELTA.md`, `docs/P1_CONTRACT.md`, `docs/P2_CONTRACT.md`, `docs/P3_CONTRACT.md`,
`docs/WOODLAND_NETWORK.md`, `docs/CABIN_ART_NOTES.md`, `docs/ASSETS_NEEDED.md`, `data/missions.json` and `tests/`.
Reveal rule kept: player-facing and public wording never names the hooded woman, never calls the daughter by that title, and never states the hidden place or the thing that takes memories as fact.

## What "P" means

"P0 .. P8" is the numbering of the phases of the Act I build plan. No single document lists all nine. What the docs say directly:

* `P1_CONTRACT.md`, `P2_CONTRACT.md`, `P3_CONTRACT.md` are the binding contracts for phases P1, P2 and P3.
* `ASSETS_NEEDED.md` and `CABIN_ART_NOTES.md` name **P4** as the cabin hub (EV-MQ-006 to 008) and say it is unstarted.
* `DESIGN_DELTA.md` lists the work as "Foundations" plus four slices, with Slice 1 = arrival and EV-MQ-001/002, Slice 2 = EV-MQ-003 to 005, Slice 3 = cabin, Slice 4 = bridge, herbarium, finale.
* P0 and P5 to P8 are **not defined in the docs yet**. The rows below mark each such mapping "inferred" and give the closest evidence. Confirm with the owner before relying on it.

## Phases table

| Phase | Name / goal | Contents | Status today | Art needed |
|---|---|---|---|---|
| P0 | Foundations and arrival (inferred; not defined in the docs yet). Closest evidence: DESIGN_DELTA "Foundations" and Slice 1 start | Arrival opening EV-EVT-001, mission EV-MQ-001 A New Home (stored in `data/missions.json` as `M01 A New Beginning`, cutscenes CS-001..003), home, pets Coco and Charlie, Oliver as player, save system, HUD, world map, town | Done (playable; M01 exists under the old id, no `EV-MQ-001` key in the data) | Existing home and town art is in; nothing blocking |
| P1 | A Garden of Our Own and The Forgotten Shed; evidence and photo system | EV-MQ-002 (garden, shed, wildflowers, EV-EVT-010 Something in the Mud), EV-MQ-003, clues EV-CL-001..004, photo EV-PH-01, `data/evidence.json`; contract `docs/P1_CONTRACT.md`; Community Garden scenes | Done (tests: `community_garden_test`, `garden_quest_flow_test`, `evidence_test`) | Delivered. Still wanted: real photograph backs, replace `photo_placeholder.png` |
| P2 | A Name from the Past | EV-MQ-004; Elder Ashby, Rose, village noticeboard, favours `fav_message`/`fav_poster`/`fav_lamp`, flags `elder_spoken`, `hale_path_done`, `northern_trail_rumour`; contract `docs/P2_CONTRACT.md` | Done (tests: `elder_people_test`, `favours_test`, `name_mission_test`) | Delivered: Elder Ashby and Rose sprites and portraits, noticeboard. Wanted: Elder Ashby walk art, Elder props |
| P3 | Signs on the Trail and the Woodland network | EV-MQ-005, puzzle EV-PZ-001 (LEAF > FENCE > LENS), trail cache, item EV-IT-021 Trail Cache Key, partial cabin map, flags `north_trail_open`, `cabin_route_known`; Woodland scenes W01..W21 (`docs/WOODLAND_NETWORK.md`); reusable `scripts/puzzle.gd`; contract `docs/P3_CONTRACT.md` | Done (tests: `trail_mission_test`, `trail_signs_test`, `symbol_puzzle_test`, `trail_flow_test`, `puzzle_test`, `woodland_network_test`). Routes past W06 stay closed | Wanted: carved leaf scene art, trail cache closed/open, symbol button faces, real partial cabin map, W02/W05/W06 overgrowth blockers, cleared-state art |
| P4 | Hale Cabin hub | EV-MQ-006 The Cabin on the Map, EV-MQ-007 Five Moments (photo puzzle EV-PZ-002, cabinet item EV-IT-031, Silas notebook EV-CL-005), EV-MQ-008 What Silas Hid (clock puzzle EV-PZ-003, unsent letter EV-CL-006, opens `woodland_passage_open` W05 to W15). Scene W06 plus new cabin interior | Not started in code: no EV-MQ-006..008 in `data/missions.json`, no cabin scenes, collision or tests. Cabin exterior and interior art delivered (`assets/cabin/`, stored only). Blocked on building the scenes and on the remaining art | Delivered: cabin exterior and interior. Needed: five cabin photographs (front and back), Silas notebook pages, unsent letter image, clock art, cabin occluder/hotspot pass, Hale family designs. Decision: W06 keeps its picture or swaps to `hale_cabin_exterior.webp` |
| P5 | Across the River (inferred) | EV-MQ-009: bridge (fishing rod OR repair materials), river stones puzzle EV-PZ-004 (moon, leaf, wave), locket, child drawing, specimen list EV-CL-007, photo PH-04. Closest scenes W12 Riverside Crossing, W13 Fisherman's Rest, Riverbank | Not started | Locket and drawing images, river stone and bridge props, rope and stone item icons exist (items not defined yet) |
| P6 | The Living Garden (inferred) | EV-MQ-010: five memory plants, herbarium stand, bloom order EV-PZ-005, hidden passage, EV-CL-008, opens `woodland_hidden_trail_open` (W17 to W19) | Not started | Thorn wall W17/W19, herbarium stand and plant art, W19/W20 garden props |
| P7 | The final truth and gathering (inferred) | EV-MQ-011: evidence connection EV-PZ-006, five memory flowers EV-PZ-007, finale at dusk, flags EV-FLAG-090..095, opens `woodland_hollow_open` (W20 to W21), lantern evening | Not started | Hollow-route barrier W20/W21, cave interior W21, finale art and designs (owner-only brief) |
| P8 | Not defined in the docs yet | Closest evidence: "postgame festival" in EV-MQ-011 and the open items (chapter titles, credits, road lock order, placeholder copy). Likely polish and release, but no document says so | Not started | Not defined |

## Current focus and next step

* P0 to P3 are built and tested. Act I is playable through EV-MQ-005.
* **P4 is the focus.** Its art (cabin exterior and interior) has been delivered but the scenes are not built.
* Next step: define the items apple, honey jar, rope and stone in `data/items.json` (icons already in `assets/items/`), then decide the W06 picture, then build the cabin scenes and EV-MQ-006..008.
* The full list of missing art is in `docs/ASSETS_NEEDED.md` and in the Figma page Game, section "11 Woodland Walk Map".

## Open questions

* Owner to confirm P0 and P5 to P8 meanings (the docs do not define them).
* `EV-MQ-001` is not a key in `data/missions.json`; the arrival mission is stored as `M01`.
