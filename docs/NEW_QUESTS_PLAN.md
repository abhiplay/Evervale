# New side quests: plan (30 December 2026)

S08 to S13 are all built (30 December 2026). The owner may still change any name or turn of the story. The six people read out in S13 (Winifred Collins, Tobias Finch, Edith Brooks, Hannah Carter, Lily West, Bert Miller) are invented names, the owner to confirm.

Different from the plan below: in S12 the camp is found by its note, and Daniel is met there after the signs; in S13 Daniel does not speak of his photograph, he comes to the gathering.

## Rules every one of them keeps

- Side quests only. None changes the main story, can fail, waits on the real clock, or shuts another quest out (`docs/STORY_CANON.md`, guardrails).
- The reveal rule holds: no name, title or hint that belongs to the end of the story (`tests/reveal_rule_test.gd`). S13 opens only after the ending, and still never prints the last name.
- The village forgets small things. Each quest touches that lightly and ends warmly.
- Each uses a place and people that exist. No new villager is needed.
- Told through `data/missions.json` and `data/side_quests.json` like S01 to S07, unless "New work" says otherwise.
- The five places are not on the town map. An objective there needs an entry in `data/destinations.json` that marks the place beside it (for the mill: the Riverbank).

## The quests

### S09 Bread from the Old Mill: Samuel, Old Mill
Opens after S01 Café Recipe.
1. Samuel (Farm) has a sack of wheat and no miller. The mill has stood shut for years, yet somebody oils the hinges.
2. George (Emporium) has had the mill key on a hook so long that he has forgotten whose it is.
3. Open the mill door at the Old Mill.
4. Set the mill going: three levers (water gate, wheel, stone) in the right order. The clues are the sounds and the marks on the millstone.
5. Take the flour to Henry (Café). He bakes; a loaf goes to Samuel.
6. Samuel owns up: he oils the hinges. He could not bear the thought of it rusting.

Reward: a mill loaf (keepsake), Samuel +10. The mill wheel sounds different afterwards.
New work: the lever puzzle (the symbol puzzle screen can carry it: three symbols, one order). Art: key, wheat sack, flour bag, loaf, three lever tiles.

### S08 One Ladder: George, Town Hall
BUILT. Opens after M03. The short, funny one. As built, the Townsman has the ladder leaning between the florist and the Emporium; Oliver takes it to George, who sends it straight back. The objective never has to name the Town Hall: the quest begins at its board, and George mentions the board to whoever talks with him.
1. The Town Hall noticeboard: "Lost: one ladder. Found: one ladder." Two different hands.
2. George lost it. He lent it to somebody, and cannot think whom.
3. The Townsman found it, and has been too polite to use it.
4. Oliver carries it back across the square. George is delighted, and lends it to the Townsman.
5. The board, next day: "Lost: one ladder."

Reward: a paper bag of George's sweets, George +10.
New work: none beyond data. Art: ladder leaning on a wall, sweets.

### S10 The Borrowed Book: Nora, School Garden
Opens after EV-MQ-004.
1. Nora (College) has an old book of river plants with five blank labels. The ink has gone, but the drawings are left.
2. Find the five plants: Riverbank, the lake (north-west), the Farm's trough, the pond in the School Garden, the waterfall on the Mountain Trail.
3. Match the plants to the drawings with Nora at the School Garden (leaf shape, flower, where it grew).
4. She writes the labels again. Inside the cover is a list of everyone who ever borrowed the book. The last line is only a pressed leaf.

Reward: Nora's plant notes (readable), Nora +10. Her five plants grow in a School Garden bed afterwards.
New work: the matching puzzle (symbol puzzle screen, five slots). Art: five small plants, five drawings for the tiles, the book.

### S11 The Lamp at the Top: Rose, Mountain Trail
Opens after EV-MQ-003.
1. Rose (Town Square) is short of breath and cross about it. Every week she carries oil up to the lantern on the Mountain Trail. This week her ankle says no.
2. Take the can of oil, and matches from George.
3. Up the Mountain Trail, evening falls. Fill and light the lantern.
4. From the bench, the lights of the valley come on one after another. Oliver adds his stone to the cairn.
5. Rose: her grandmother began it, for somebody who was late home. Nobody remembers who. It seemed wrong to stop.

Reward: a small brass lamp for the cottage, Rose +10. The lantern on the trail stays lit.
New work: night on the Mountain Trail during the quest (`scripts/evening.gd`), lights in the valley. Art: oil can, brass lamp, lit lantern.

### S12 A Night Under Canvas: Daniel and Amelia, Campground
Opens after EV-MQ-006.
1. The camp by the lake: fire lit, bed made, nobody there.
2. It is Daniel's. He has been out since dawn after a heron, and has no picture of it yet.
3. Find a feather, tracks and a fish bone round the lake. They show where the heron fishes.
4. Daniel gets his picture, and lends Oliver the camp for a night.
5. Oliver and Amelia by the fire. She draws the stars: join them up into three shapes, and she names each one.

Reward: Amelia's star drawing (keepsake, can be looked at), the heron photograph, Amelia +10, Daniel +5.
New work: the star drawing (a small new screen), night at the Campground, a heron. Art: heron, feather, tracks, star drawing, Oliver and Amelia sitting by the fire.

### S13 The Names Aloud: Elder Ashby, Town Hall
Opens after the ending. The quiet one, and the last.
1. Ashby: at the lantern festival they used to read the village's names aloud. The list is in the Town Hall, and half of it is bare.
2. Collect the missing names. Each villager gives one: somebody they miss, and one thing about them. Henry, Eleanor, Walter, Samuel, Rose, George.
3. Daniel remembers the pale corner of his photograph (S06), if that quest was done.
4. Lantern night at the Town Hall. The names are read. Ashby leaves a silence for the last one, and somebody in the crowd answers to it.

Reward: a paper lantern for the cottage, Ashby +10.
New work: the gathering scene (`scripts/lantern_evening.gd` shows how), and care with the reveal rule. Art: the list, one paper lantern.

## Not given a quest, on purpose

Evelyn. What becomes of her is still an open question in `docs/DESIGN_DELTA.md` ("Still open"). A quest would settle it by accident. The owner decides first.

## Suggested order

| Order | Quest | Size | Why then |
|---|---|---|---|
| 1 | S08 One Ladder | Small | Built |
| 2 | S09 Bread from the Old Mill | Medium | Built. Carries on from Henry's cake; reuses the puzzle screen |
| 3 | S10 The Borrowed Book | Medium | Built. Sends Oliver to the most places |
| 4 | S11 The Lamp at the Top | Medium | Built. First night outside the village |
| 5 | S12 A Night Under Canvas | Large | Built. New screen, new animal, sitting poses |
| 6 | S13 The Names Aloud | Large | Built. Best last: it can use the people of all the others |

## Tests each one needs

Begins only when it should; every step in order from a new save; closing the game between any two steps loses and doubles nothing; the objective names the right place; the main story's objective is unchanged; `reveal_rule_test` passes; the whole game can still be finished without it.
