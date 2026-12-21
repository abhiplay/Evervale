# P1 contract: canon beats for EV-MQ-002, the evidence and photo system, and EV-MQ-003 The Forgotten Shed

Source of truth: `docs/STORY_CANON.md` (digest of the owner's updated story and quest document), `docs/GARDEN_QUEST.md` (what is built),
`docs/GARDEN_ART.md`. Project rules: `CLAUDE.md`. Everything below is binding for the three parts built in parallel.

## EV-MQ-003 The Forgotten Shed (the content, from the document)
Prerequisite: EV-MQ-002 complete AND (flag `mud_event_done` OR clue EV-CL-003 collected). Start: "Return to the shed to collect the
watering can and inspect old gardening materials." Objectives, any order after the can: (1) return the watering can (put it back in the
shed: the can leaves the inventory), (2) inspect the gardening journal, (3) inspect the first photo fragment, (4) examine the pressed flower
or root mark. Story beat: the journal belongs to Arthur's wife and holds Hale family notes; Amelia is not present, so Oliver notes the
botanical annotations do not look like ordinary local plants (Amelia identifies them at the cottage later: EV-CHR-010). Outcome: clue
EV-CL-004 discovered ("Arthur Hale" enters the journal), photo EV-PH-01 unlocked, reward the old seed packet (item) and the optional garden
recipe (flag). **No timed or missable event; every object stays inspectable on revisit; the mission completes exactly once.**
Player-facing text must not name Mara or say the daughter is the Hollow Witch (see the reveal order in STORY_CANON.md): say "the little girl".

## Names (use exactly these)
- Mission `EV-MQ-003` in `data/missions.json` (main, appended after EV-MQ-002). Steps (title / until): "Return the old watering can"
  `flag:shed_can_returned` (destination `community_garden`); "Look through the old gardening things" until all of
  `flag:shed_journal_read`, `flag:shed_photo_seen`, `flag:shed_flower_seen` (three sub-steps or one step with `{shed_looked}` of 3 in the text;
  the objective text may use a new counter placeholder added to `MissionTracker._fill`); completion conditions: the three flags plus
  `flag:shed_can_returned`.
- World-state flags: `shed_can_returned`, `shed_journal_read`, `shed_photo_seen`, `shed_flower_seen`, `recipe_garden_tonic`.
- Item `seed_packet_old` ("Old seed packet") in `data/items.json`; the gardening journal and the photo are **evidence**, not inventory items.
- Evidence ids: clue `EV-CL-004` (gardening journal), photo `EV-PH-01`. Both live in `data/evidence.json` (below) and `EV-CL-004` also in `data/clues.json`.
- Photo back symbol name: `LEAF`.

## Evidence and photo system (SaveSystem + data + UI)
`data/evidence.json`: `{"evidence": [ {id, kind: "clue"|"photo", title, facts: [..], text_alternative, front?, back?, back_symbol?, zoom_points: [{id, rect: [x, y, w, h] as FRACTIONS of the image 0..1, text}] } ]}`.
`SaveSystem.state.evidence`: dict id -> `{status: "discovered"|"examined"|"connected"|"resolved", points: [zoom point ids examined], hints: int}`.
Save schema: `SAVE_VERSION` 3 with a migration (old saves get an empty `evidence` dict and their collected clues marked discovered).
API in `scripts/save_system.gd`: `discover_evidence(id) -> bool` (true when new; also notifies "Journal: <title>"; clues also go to
`collected_clues` as today), `examine_evidence(id, point_id := "") -> bool` (marks examined; records a zoom point), `evidence_status(id) -> String`
("" when unknown). `add_clue` keeps working and calls `discover_evidence`. Signal `HudEvents.evidence_changed(id)`.
Condition kinds in `MissionTracker.condition_met` and `GameData.CONDITION_KINDS`: `evidence:<id>` (discovered or better) and `examined:<id>` (examined or better).
Photo viewer: `HudEvents.photo_view_requested(photo_id)` opens a viewer (reuse `scripts/item_viewer.gd`'s photo front/back flip) that shows the
photo, flips to the back (back symbol), highlights each zoom point (clickable, keyboard reachable) with its text and a text alternative for the
whole photo; examining a point calls `examine_evidence`; closing the viewer examines the photo itself. The Journal screen gets a Photographs
section (discovered photos; selecting one opens the viewer) and shows clue/photo **facts** (the observation text), never theories or names not yet
earned. `GameData.validate` is extended: duplicate ids across evidence/clues/items, mission conditions that refer to unknown evidence ids, missions whose
`availability_conditions` refer to unknown missions (exists), evidence records without text alternatives.
EV-PH-01 record: kind photo, title "The Hale family in the garden"; facts: Arthur, his wife and their little daughter at the community garden in
spring; young raised beds; the old watering can; an unusual flower at the edge of the frame that blooms outside its season. Zoom points: the
unusual flower (background, right edge), the watering can, the little girl. Back symbol `LEAF` (leaf drawn on the back; pencil note
"the journal"). Images are placeholders until the owner's art arrives: front `res://assets/items/photo_box_front.webp`, back `res://assets/items/photo_box_back.webp`
(replace later by `assets/items/ph01_front.png` / `ph01_back.png`; keep the paths in the data only).
EV-CL-004 record: kind clue, title "Gardening journal"; facts: the notebook of Arthur Hale's wife: plant notes, sketches of unusual roots, the
Hale surname beside a note about a garden that must never be allowed to die; a pressed flower with an unusual root pattern. Journal pages
placeholder image `res://assets/items/letter_arthur.webp` (replace later by `assets/items/journal_*.png`).

## Where it happens
In the Community Garden scene (`scripts/community_garden.gd`, shed at the top right, door side facing south, `SHED_USE` in front of the door).
Once EV-MQ-003 is on, in front of the opened shed: (a) "Put the watering can back" (needs the can in the inventory; removes it; sets
`shed_can_returned`; Oliver line), (b) the workbench interactions: "Look at the old journal" (opens the journal pages in the item viewer,
discovers `EV-CL-004`, sets `shed_journal_read`), "Look at the photograph" (discovers `EV-PH-01`, opens the photo viewer, sets `shed_photo_seen`),
"Look at the pressed flower" (Oliver line about the root pattern and the flower that is out of season; sets `shed_flower_seen`). After the mission the
same interactions stay (re-view, no duplicates). Completion reward, exactly once, flag first: item `seed_packet_old`, flag `recipe_garden_tonic`,
notification, then `MissionTracker.update()`.

## EV-MQ-002 canon beats (small, same release)
Scent: at the mud verge add an optional fourth inspect spot (an unusual scent, an earthy sweetness like crushed flowers in cold air); Coco reacts
when present (she already sniffs), and it stays inspectable when Coco is absent; it is optional and never changes the three-clue requirement
or `mud_event_done`; flag `mud_scent_seen`. Out-of-season bloom: in the cottage finale (garden_quest.gd) Amelia notices one of the planted flowers
already in bloom out of season and treats it as a curiosity (one short line before her closing lines). Oliver's clue lines in `scripts/mud_event.gd`
change from "small" prints to **human-sized prints that lead away from the maintained path and stop where no path is visible**; the fabric line mentions
a stitched, repeating trim; the tree line says the marker is the same as on the paper and may repeat along a route.

## Ownership (no other edits)
| Part | Owns |
|---|---|
| A Evidence and photos | `scripts/save_system.gd`, `scripts/game_data.gd`, `scripts/mission_tracker.gd`, `scripts/ui/hud_events.gd`, `scripts/item_viewer.gd`, `scripts/ui/journal_screen.gd`, `scripts/ui/main_hud.gd` (viewer/journal wiring only), `data/evidence.json`, `tests/save_migration_test.gd`, `tests/journal_test.gd`, new `tests/evidence_test.gd`, `tests/photo_viewer_test.gd` |
| B The Forgotten Shed | `data/missions.json`, `data/items.json`, `data/clues.json` (add EV-CL-004 only), `data/destinations.json`, `scripts/community_garden.gd`, new `tests/shed_quest_test.gd`, `tests/shed_quest_flow_test.gd` |
| C Canon beats for EV-MQ-002 | `scripts/mud_event.gd`, `scripts/garden_quest.gd`, `tests/community_garden_test.gd`, `tests/garden_cottage_test.gd`, `tests/garden_quest_flow_test.gd` (only to follow the new text/beats) |

Rules: no `class_name` in new scripts; no new image files; do not run Godot `--import`; keep every existing quest test green; the flags and ids above
are exact; code and data stay data-driven; every one-shot writes its flag before granting rewards; skipping or reloading never duplicates a reward.
