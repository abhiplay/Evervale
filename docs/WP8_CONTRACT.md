# WP8 contract: the optional small events

Written after the build, from the code and data. Source: `docs/FULL_GAME_BUILD_PLAN.md` section 11. Everything is in `scripts/ambient_events.gd`; no quest needs any of it, and nothing can fail or be used up.

| Id | Where | When | What | Leaves behind |
|---|---|---|---|---|
| EV-AMB-010 | W06, the trail north | EV-MQ-006 done, until the hooded woman is met | A light up the trail; looking at it puts it out | `distant_lantern_seen` |
| EV-AMB-020 | Town square, by the café | EV-MQ-004 done, hidden on lantern evening | A boarded-up window above the café; nobody can say who lived there | nothing |
| EV-AMB-030 | W18, the path south that leads nowhere | EV-MQ-010 on, until the new pact; once | A voice like Amelia's, while she is beside him | `ambient_voice_heard` |
| EV-AMB-040 | | | Already told by CS-012 | |
| EV-CHR-010 | Cottage front | EV-MQ-010 or 011 on, EV-CL-004 and a memory plant held, before the new pact; once | Amelia knows the plant from the journal | `bloom_noticed` |
| EV-CHR-020 | W06, by the bench | while the boat (from EV-MQ-009) or the machete (from EV-MQ-010) is still to be found | Coco sits there and sniffs that way | `coco_scent_met` |
| EV-CHR-021 | Ground floor | care from the start; the food after EV-MQ-003 | Pet her, roll her the apple, show her the honey, each counted once; while EV-MQ-008 is on and its clock is not set, she then has a slip with the first hint of EV-PZ-003 | `coco_cares`, `kitchen_apple_taken`, `kitchen_honey_taken`, `coco_slip_found`, `coco_slip` |
| EV-ACT-010 | W13, the shore by the dock | always | A bottle with a note, which stays there | nothing |
| EV-ACT-020 | Community Garden, the narrow bed by the path | EV-MQ-003 done; once | A clay token | `soil_token_found`, `soil_token` |
| EV-ACT-030 | W06, beside the cabin door | EV-MQ-006 done | Dry ground under the eaves; lines only | nothing |

## Files
`scripts/ambient_events.gd`; the `"scripts"` key of `data/woodland/W06.json`, `W13.json` and `W18.json`; one guarded hook each in `town_square.gd`, `community_garden.gd`, `exterior_home.gd` and `home_floor1.gd`; `data/map_events.json` (Evelyn's message about the kitchen); `data/items.json` (`soil_token`, `coco_slip`: outside the package's file list); `scripts/scene_walkers.gd` (a walk whose scene is freed ends quietly, and what waits for it does not go on).

## Where it differs from the plan
- Coco does not follow in the woodland; her following belongs to EV-MQ-002. She sits at one place by the cabin instead.
- The bottle lies on the shore, not in the crate, which already gives the fishing rod.
- Nothing in the game gave the apple or the honey, so both can be taken from the kitchen, once each.
- The hint is Coco's slip of paper. The puzzle's own attempts and hints are not touched.
- The Coco bond (0 to 100) stays deferred.

**Tests:** `ambient_events_test`. **Unverified (manual):** the mood of the lines and drawings, all placeholders.
