# Evervale story canon (digest of "Evervale_Complete_Story_and_Quest_Design.docx", the updated production draft)

This is the working digest the team builds from. The owner's document supersedes the earlier human-only / ecologically ambiguous
framing. IDs below are implementation keys and are never renamed without a save migration. **One owner correction to the
document: Coco is a cat** (an orange tabby kitten with a red collar and bell), not a dog.

## Premise and tone
Dark-fairytale cozy life sim: peaceful home-building first, a gentle uncanny mystery second; atmospheric and occasionally eerie,
never survival horror; no combat in the core design; the finale is not a boss fight. Oliver (the player) and Amelia (companion and
active co-investigator, botanically knowledgeable) move to Evervale with Coco to build a quiet life.

Evervale stands over an ancient place, **the Hollow**, which preserves things close to disappearing (memories, names, objects,
places, people) at a cost: **the Unremembered** takes what the living stop remembering and imitates absorbed voices and forms
without understanding the love behind them. The **village pact**: the first settlers kept it dormant by shared remembrance: a
garden above the Hollow's roots, flowers kept, **lanterns outside the homes each autumn**, names and stories spoken together.
The meaning faded; the habit remained; the Hollow stirs.

**The Hollow Witch is Mara Hale, Arthur Hale's daughter**: she entered the Hollow in a great autumn storm to stop the Unremembered
reaching the village; it changed her and bound her to its roots. She accepted the guardian role but wants to be remembered as a
person. Arthur (a botanist) searched for her and did not return. Arthur's wife kept the garden alive and left the journal (fate
**open**). Professor Silas (Arthur's research partner) learned Mara survived, hid the truth, sought a way to free her without
releasing the Unremembered (his part today: settled below).

## Locked / open decisions
- LOCKED: tone; Mara Hale is the Hollow Witch; the Hollow and the Unremembered are supernatural; Mara returns to the village after the
  finale (residents remember her at different speeds); the player controls Oliver; the canonical ending is a **collective new pact**.
- SETTLED by the owner (1 January 2027): Silas lives. He teaches botany at the College and hides his part. He harmed nobody, but he shares
  the blame: he found the daughter alive, promised her silence, and let Arthur go on searching until Arthur did not come home. What became
  of Arthur stays open, and Silas says he never learned it. Seven scenes: he denies knowing the Hales and knows too much (EV-MQ-004); the
  third photograph shows him with the family, his name scratched out on the back (007); Oliver confronts him and the player shows or hides
  the notebook (008); he is seen on the far bank (009); he confesses (010); he faces her on lantern evening. The choice never blocks anything.
- His study (2 January 2027, optional): after the photograph the College door is open a crack. They find that he watches them, has pinned
  their house on his map, walks by the river, and carries bread and candles to somebody every week. He comes to the door, lets them go on,
  and leaves a note: "You should have asked me." It says nothing of who the food is for until he tells them himself, after EV-CL-008.
- The two neighbours once called Townsman and Townswoman are Barnaby Pell and Hattie. Ids and asset folders keep the old words.
- SETTLED by the owner (1 January 2027): how the Unremembered is SHOWN. A very tall, thin figure of dark roots and bark with a crown of bare
  branches and two pale eyes (`scripts/forest_spirit.gd`). It is no companion of the hooded woman: she holds it back. Seen six times, a little
  better each time: in the trees after she runs from the shed (003), behind her in the cabin window (006), on the far bank where Silas stood
  (009), by the stream on the root path, where Coco will not go near it (010), on the east path of the old garden, calling as "Amelia?" while
  she steps in between (011), and for a moment in the ending. The promise sends it back. Never named, explained, touched or fought.
  Whether this is its true form is not said.
- OPEN (do not resolve): the Unremembered's origin and true form; the fate of Arthur's wife; the mechanics of
  time in the Hollow and the full chronology; whether other guardians existed.
- NOT IN CORE: combat.

## Reveal order (protect the mystery)
Act I: the Hales existed, residents disagree, someone has been near the woods. Early Act II: the cabin and five photos connect to
the Hales and Silas. Late Act II: something takes memories and imitates familiar voices; Silas knew more. Act III: the garden plants
connect to a hidden place; the Witch may be protecting the village. Act IV: Mara is the Hale daughter; shared remembrance can renew
the boundary. **The journal states observations and uncertainty and must not name Mara as the hooded woman before the final evidence
connection (EV-PZ-006 / EV-FLAG-090).** Player-facing text before then says "the daughter" and "the hooded woman".

## Quest spine (all main, stable IDs)
| ID | Title | Gate and outcome (short) |
|---|---|---|
| EV-MQ-001 | A New Home | unpack, clear three debris nodes, meet two residents; unlocks gardening, bench, village board |
| EV-MQ-002 | A Garden of Our Own | needs MQ-001, first night save, a watered plot; three wildflowers, map pin from VIL-01, the old shed, decorate three sockets; **Coco reacts to an unusual scent, Amelia notices a flower blooming out of season (a curiosity)**; Community Garden discovered, +15 Amelia affinity, EV-EVT-010 eligible |
| EV-MQ-003 | The Forgotten Shed | return the watering can; inspect the gardening journal (EV-CL-004, "Arthur Hale" enters the journal), the first photo fragment (EV-PH-01), a pressed flower or root mark; old seed packet / optional garden recipe; no timed event, evidence stays inspectable |
| EV-MQ-004 | A Name from the Past | speak to the elder; two resident favours OR read the journal and ask one designated resident; inspect the village noticeboard; contradictory resident memories, first memory-lapse flag, northern trail rumour and Arthur cabin lead (two acquisition paths) |
| EV-MQ-005 | Signs on the Trail | needs EV-CL-001..003; inspect three tree symbols in any order, infer LEAF > FENCE > LENS (EV-PZ-001); trail cache; EV-IT-021 Trail Cache Key, partial cabin map; north trail and cabin route unlock |
| EV-MQ-006 | The Cabin on the Map | reach the cabin; study, clock, cabinet, five-photo display; a window reflection shows a figure not in the room; cabin becomes a hub; all five photos; EV-AMB-010 eligible |
| EV-MQ-007 | Five Moments | order the five photos (season, fence, Silas notebook dates, Mara's age) and decode the reverse symbols (EV-PZ-002); the professor is recognised in PH-03; cabinet access EV-IT-031, EV-CL-005 notebook signed "S." |
| EV-MQ-008 | What Silas Hid | ask the professor about the photograph, read the notebook, set the clock (EV-PZ-003: "third bell after dusk" + 9:15 sketch), the unsent letter EV-CL-006; bridge route unlocked, storm date |
| EV-MQ-009 | Across the River | bridge (fishing rod OR repair materials); river stones (EV-PZ-004: moon, leaf, wave); locket, child drawing, specimen list (EV-CL-007) |
| EV-MQ-010 | The Living Garden | find or grow five memory plants (two acquisition methods each, no real-time wait), herbarium stand, bloom order (EV-PZ-005), hidden passage, EV-CL-008 Silas confession, taken to him at the College |
| EV-MQ-011 | The Hollow Truth | EV-PZ-006 (connect cloak to fabric, locket to child, Silas to survival), meet Mara, five memory flowers (EV-PZ-007), the Unremembered's imitations, choose to renew the pact collectively; flags EV-FLAG-090..095; lantern evening, postgame festival |

## Evidence (EV-CL) and photographs (EV-PH)
EV-CL-001 strange footprints (**human-sized** prints that lead away from the maintained path and stop where no path is visible);
EV-CL-002 torn fabric (branch beside the prints; its **stitched motif matches the cloak in EV-PH-05**); EV-CL-003 tree symbol
(matches the folded paper; repeats at three route points); EV-CL-004 gardening journal (old shed; Arthur's wife's plant notes, the
Hale surname, a pressed flower with an unusual root pattern); EV-CL-005 notebook signed "S." (cabinet); EV-CL-006 unsent letter (clock
compartment); EV-CL-007 locket and drawing (river cache); EV-CL-008 Silas confession (hidden passage).
Photos: PH-01 the Hale family at the original community garden (young beds, watering can, an unusual flower in the background; the
daughter youngest) back LEAF; PH-02 Arthur and wife outside the cottage with the repaired fence (a window reflection shows a figure
not present) back FENCE; PH-03 Arthur and a younger Silas cataloguing a rare plant, Arthur's wife and daughter behind them (notebook date predates the storm; root pattern like the
Hollow mark) back LENS; PH-04 Mara as a child at the river stones holding the locket (the reflection shows an entrance not visible
from the bank) back WAVE; PH-05 an adult hooded woman beside an ancient tree near the cabin (face hidden; cloak motif; the date is
impossible against the family timeline) back HOLLOW. Reverse symbols read LEAF > FENCE > LENS > WAVE > HOLLOW.

## Five memory flowers (EV-PZ-007) and the finale
Belonging (founders, the first shared garden), Love (the Hale family's ordinary life: PH-01, PH-02, locket, journal), Sacrifice
(Mara's choice: PH-05, CL-008), Truth (Silas's research: CL-005, CL-006, CL-008), Promise (the original pact: lanterns, resident
memories). Finale "Remember Evervale": at dusk or with a lantern (never weather-dependent), Mara warns them away, three dialogue tones
all reach the truth, the Unremembered imitates familiar voices (no boss), the five flowers are restored, the village gathers for
lantern evening, a new shared pact replaces the one-guardian arrangement, Mara returns. Ending image: Oliver, Amelia and Coco outside
the cottage; Amelia places a flower beside Oliver; Mara under a tree; a tall silhouette behind her that is gone when he looks again;
final line: "Some things are forgotten because they are gone. Others are forgotten because they are waiting."
Flags: EV-FLAG-090 Truth Understood, 091 Respectful Approach, 092 Guarded Approach, 093 Garden Restored, 094 New Pact Established,
095 Five Flowers Restored.

## Events
EV-EVT-001 arrival opening; EV-EVT-010 Something in the Mud; EV-CHR-010 Amelia notices a bloom (bring any memory plant home after
CL-004); EV-CHR-020 Coco follows a scent; EV-CHR-021 Coco finds a keepsake (three care interactions and MQ-008: one free hint);
EV-ACT-010 fishing bottle note; EV-ACT-020 garden soil token; EV-ACT-030 cabin rain shelter; EV-AMB-010 distant lantern (dusk, north
trail, after MQ-006); EV-AMB-020 a house no one remembers; EV-AMB-030 familiar voice (Act III, leave safely, no chase); EV-AMB-040
photograph changes (after MQ-007, before MQ-011); EV-OBJ-010 photo zoom points with text alternatives; EV-OBJ-020 rumour board.
Coco bond 0-100 (25 cosmetic reactions, 50 one scent hint a day, 75 optional keepsake). **No main quest depends on Coco, a missable
ambient event, weather, real-time seasons, or high affinity.**

## Guardrails
No early-villain Witch; no health-bar Unremembered; Mara is a guardian with agency, never a helpless victim; Amelia is never passive;
the fifth photo's impossible chronology is a clue, not an error; keep cozy life-sim loops available in every act; every quest, event,
clue, puzzle, unlock and flag has a stable ID, trigger, dependency, outcome and save representation; a skipped cutscene commits the same
outcome; events are deterministic, idempotent and skippable; hints prevent dead ends and wrong deductions are reversible.

## Mapping to the project
GameState = `SaveSystem` (bump `SAVE_VERSION` for new fields); QuestService = `MissionTracker` + `data/missions.json`; EventDirector =
the one-shot/flag pattern of `scripts/mud_event.gd` and `scripts/garden_quest.gd`; EvidenceJournal = `scripts/ui/journal_screen.gd`
and the evidence data; DialogueDirector = `scripts/scene_dialogue.gd`; CompanionController = `scripts/coco_follower.gd`. The document's
opening (a car arrives; no Evelyn) differs from the current opening and is reconciled in a separate task.
