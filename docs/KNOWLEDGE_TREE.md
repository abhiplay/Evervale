# Evervale - Knowledge Tree

Generated from the project data files (`data/*.json`), not from design docs. Each branch names the file it came from. Regenerate if the data changes.

```
Evervale
|-- 1. World
|-- 2. Story progression (missions)
|-- 3. Knowledge (clues and items)
|-- 4. People (characters)
`-- 5. Cutscenes
```

## 1. World  (`locations.json`, `floor_plans.json`)

- **Home** (`home`) - in demo; scene: `res://scenes/ExteriorHome.tscn`
  - room: Ground floor (`ground_floor`)
  - room: Upstairs bedroom (`bedroom`)
  - link: ground_floor -> bedroom (stairs, Stairs)
  - link: ground_floor -> outside (door, Front door)
- **Town Square** (`town_square`) - in demo; scene: `res://scenes/TownSquare.tscn`
- **Café** (`cafe`) - in demo
  - room: Café (`cafe`)
  - link: cafe -> outside (door, Town Square)
- **Bookshop** (`bookshop`) - not in demo
  - room: Bookshop (`bookshop`)
  - link: bookshop -> outside (door, Town Square)
- **General Store** (`general_store`) - not in demo
- **Library** (`library`) - in demo; scene: `res://scenes/LibraryReception.tscn`
  - room: Balcony Stacks (`library_balcony`)
  - room: Main Reading Hall (`library_main_hall`)
  - room: Reception (`library_reception`)
  - room: Restricted Section (`library_restricted`) - locked until `library_restricted_open`
  - room: Right Wing (`library_right_wing`)
  - link: library_reception -> outside (door, Front door)
  - link: library_reception -> library_main_hall (door, Main hall)
  - link: library_main_hall -> library_balcony (stairs, Stairs)
  - link: library_main_hall -> library_right_wing (door, Right wing)
  - link: library_reception -> library_right_wing (door, Right wing)
  - link: library_right_wing -> library_restricted (door, Gate)
- **Old Temple** (`temple`) - not in demo; scene: `res://scenes/TempleCourtyard.tscn`
- **Forest** (`forest`) - not in demo; scene: `res://scenes/Forest.tscn`
- **Lake** (`lake`) - not in demo; four connected blocks: `res://scenes/Lake.tscn` (north-east, entered from the map), `LakeNW.tscn`, `LakeSW.tscn`, `LakeSE.tscn`
- **Mountain Trail** (`mountain_trail`) - not in demo; entered from the Viewpoint, not on the map
- **Viewpoint** (`viewpoint`) - not in demo; scene: `res://scenes/Viewpoint.tscn`
- **Campground** (`campground`) - not in demo; entered from the lake, not on the map
- **Farm** (`farm`) - not in demo; Samuel Carter
- **Greenhouse** (`greenhouse`) - not in demo
- **Riverbank** (`riverbank`) - not in demo
- **Old Mill** (`old_mill`) - not in demo; entered from the Riverbank, not on the map
- **Beach** (`beach`) - not in demo; scene: `res://scenes/Beach.tscn`
- **Lighthouse** (`lighthouse`) - not in demo; scene: `res://scenes/LighthouseFront.tscn`
- **Evervale College** (`college`) - not in demo; Nora Ellis
- **School Garden** (`school_garden`) - not in demo; entered from the College, not on the map
- **Town Hall** (`town_hall`) - not in demo; entered from the Town Square, not on the map
- **Hollow Cave** (`hollow_cave`) - not in demo; scene: `res://scenes/CaveEntrance.tscn`
- **Underground Facility** (`underground_facility`) - not in demo
- **Forest cabin** (`forest_cabin`) - not in demo
- **Research Laboratory** (`research_lab`) - not in demo
- **Residential Neighbourhood** (`residential`) - not in demo; Eleanor Finch
- **Abandoned Station** (`abandoned_station`) - not in demo

## 2. Story progression  (`missions.json`)

Each mission lists what unlocks it, where it starts, what completes it, and the cutscenes it triggers.

### Main missions, band 1-3

- **M01 - A New Beginning** (main) at `home`, starts with Amelia Bennett
  - summary: Move in, unpack, meet Coco and Charlie, learn movement and interaction.
  - unlocked by: (available from the start)
  - completes when: flag:opening_stage=done, flag:house_task=done, talked_to:coco, talked_to:charlie, cutscene:CS-003
  - cutscenes: CS-001, CS-002, CS-003
- **M02 - First Steps** (main) at `town_square`, starts with Amelia Bennett
  - summary: Explore the town, meet residents, discover shops and map navigation.
  - unlocked by: mission_complete:M01
  - completes when: talked_to:henry_collins
- **M03 - A Warm Welcome** (main) at `cafe`, starts with Amelia Bennett
  - summary: Meet local characters and establish early relationships.
  - unlocked by: mission_complete:M02
  - completes when: visited:cafe, flag:cafe_welcome_done

### Main missions, band 4-5

- **M04 - The Old Floorboard** (main) at `home`, starts with Amelia Bennett
  - summary: Find the loose floorboard and Arthur's hidden compartment: photograph, letter, brass key, map and research documents.
  - unlocked by: mission_complete:M03
  - completes when: flag:house_plank_found, opened:hidden_box, flag:box_talk_done
  - cutscenes: CS-004
- **M05 - 2:17 AM** (main) at `home`, starts with Amelia Bennett
  - summary: The radio activates and delivers the warning transmission.
  - unlocked by: mission_complete:M04
  - completes when: flag:radio_217_heard

### Main missions, band 6-10

- **M06 - Stories of the Past** (main) at `library`, starts with Amelia Bennett
  - summary: Margaret identifies Arthur and Voss in the photograph.
  - unlocked by: mission_complete:M05
  - completes when: (none listed)
  - cutscenes: CS-005
- **M07 - The Missing Page** (main) at `library`, starts with Amelia Bennett
  - summary: Discover removed records and a reference to restricted college archives.
  - unlocked by: mission_complete:M06
  - completes when: (none listed)
  - cutscenes: CS-006
- **M08 - The Old Temple** (main) at `temple`, starts with Amelia Bennett
  - summary: Find the 1891 diary, witch symbol and folklore account.
  - unlocked by: mission_complete:M07
  - completes when: (none listed)
- **M09 - Someone Remembers** (main) at `town_square`, starts with Amelia Bennett
  - summary: An elderly resident briefly remembers Arthur, then becomes confused.
  - unlocked by: mission_complete:M08
  - completes when: (none listed)
- **M10 - The Daughter's Secret** (main) at `town_square`, starts with Amelia Bennett
  - summary: Evelyn admits Arthur is her father and that she placed the radio. The radio later says, “Evelyn... I'm sorry.”
  - unlocked by: mission_complete:M09
  - completes when: (none listed)

### Main missions, band 11-15

- **M11 - A Walk in the Woods** (main) at `forest`, starts with Amelia Bennett
  - summary: Find an abandoned equipment station and the recurring symbol.
  - unlocked by: mission_complete:M10
  - completes when: (none listed)
- **M12 - The Lighthouse Keeper** (main) at `lighthouse`, starts with Amelia Bennett
  - summary: Use Arthur's brass key to access storage and discover his journal and missing-page references.
  - unlocked by: mission_complete:M11
  - completes when: (none listed)
- **M13 - Beneath the Surface** (main) at `lake`, starts with Amelia Bennett
  - summary: Find a research container and participant records.
  - unlocked by: mission_complete:M12
  - completes when: (none listed)
- **M14 - The Greenhouse Journal** (main) at `greenhouse`, starts with Amelia Bennett
  - summary: Find plant/perception research and a drawing captioned, “She was here before the machine.”
  - unlocked by: mission_complete:M13
  - completes when: (none listed)
- **M15 - The College Archives** (main) at `college`, starts with Amelia Bennett
  - summary: Find restricted research and Silas Wren's signature. Oliver notices Silas watching the couple.
  - unlocked by: mission_complete:M14
  - completes when: (none listed)

### Main missions, band 16-20

- **M16 - Secrets of the Farm** (main) at `farm`, starts with Amelia Bennett
  - summary: Samuel remembers Arthur being taken away after the lighthouse incident.
  - unlocked by: mission_complete:M15
  - completes when: (none listed)
- **M17 - The River Remembers** (main) at `riverbank`, starts with Amelia Bennett
  - summary: Recover a metal case, damaged tapes and an original team photograph with Silas scratched out.
  - unlocked by: mission_complete:M16
  - completes when: (none listed)
- **M18 - The Viewpoint** (main) at `viewpoint`, starts with Amelia Bennett
  - summary: Find a signal diagram and a route clue to the underground facility.
  - unlocked by: mission_complete:M17
  - completes when: (none listed)
- **M19 - The Last Witness** (main) at `lighthouse`, starts with Amelia Bennett
  - summary: Thomas Reed confirms Arthur survived and was moved underground; Silas continued the experiments.
  - unlocked by: mission_complete:M18
  - completes when: (none listed)
- **M20 - The Truth About Silas** (main) at `college`, starts with Amelia Bennett
  - summary: Confront Silas, uncover his motive and escape as the system becomes active.
  - unlocked by: mission_complete:M19
  - completes when: (none listed)

### Main missions, band 21-25

- **M21 - Pieces of the Past** (main) at ``, starts with Amelia Bennett
  - summary: Collect five memory triggers that can help restore Arthur's memories.
  - unlocked by: mission_complete:M20
  - completes when: (none listed)
- **M22 - The Hidden Place** (main) at `underground_facility`, starts with Amelia Bennett
  - summary: Reach the hidden facility beneath the lighthouse grounds.
  - unlocked by: mission_complete:M21
  - completes when: (none listed)
- **M23 - The Man Who Forgot** (main) at `underground_facility`, starts with Amelia Bennett
  - summary: Find Arthur. Evelyn reunites with him, but he cannot initially recognize her.
  - unlocked by: mission_complete:M22
  - completes when: (none listed)
- **M24 - The Final Transmission** (main) at `lighthouse`, starts with Amelia Bennett
  - summary: Stop Silas restarting or controlling the system, solve the frequency puzzle and expose the human conspiracy. Arthur's memories do not instantly return.
  - unlocked by: mission_complete:M23
  - completes when: (none listed)
- **M25 - The Woman Who Was Never There** (main) at `forest_cabin`, starts with Amelia Bennett
  - summary: Complete the human story, then uncover the optional cabin and the five photographs that leave the Hollow Witch mystery unresolved.
  - unlocked by: mission_complete:M24
  - completes when: (none listed)

### Side missions

- **S01 - Cafe recipe** (side) at `cafe`, starts with Henry Collins
  - summary: Find ingredients or a family recipe and help Henry test it.
  - unlocked by: (available from the start)
  - completes when: (none listed)
  - rewards: Recipe, relationship progress and a small personal story.
- **S02 - Forgotten garden** (side) at ``, starts with Amelia Bennett
  - summary: Restore a neglected garden with seeds, tools and time.
  - unlocked by: (available from the start)
  - completes when: (none listed)
  - rewards: Garden access, flowers and a neighbour story.
- **S03 - Lost postcards** (side) at ``, starts with Amelia Bennett
  - summary: Find scattered postcards around Evervale and return them.
  - unlocked by: (available from the start)
  - completes when: (none listed)
  - rewards: Collectible set and town history.
- **S04 - Charlie's discovery** (side) at ``, starts with Amelia Bennett
  - summary: Walk Charlie and follow a scent trail to a harmless hidden item.
  - unlocked by: (available from the start)
  - completes when: (none listed)
  - rewards: Pet bond, keepsake or optional clue.
- **S05 - Coco's favourite corner** (side) at `home`, starts with Amelia Bennett
  - summary: Observe where Coco rests and decorate the spot.
  - unlocked by: (available from the start)
  - completes when: (none listed)
  - rewards: Pet interaction and home decoration.
- **S06 - Old photograph** (side) at ``, starts with Daniel Foster
- **S08 - One Ladder** (side) at `town_hall`, begins at the noticeboard: George Miller and the Townsman
- **S09 - Bread from the Old Mill** (side) at `farm`, starts with Samuel Carter, after S01: the Old Mill, a puzzle
- **S10 - The Borrowed Book** (side) at `college`, starts with Nora Ellis, after EV-MQ-004: five river plants, a puzzle
- **S11 - The Lamp at the Top** (side) at `town_square`, starts with Rose West, after EV-MQ-003: the Mountain Trail by night
- **S12 - A Night Under Canvas** (side) at `campground`, begins at the tent, after EV-MQ-006: Daniel Foster's heron, Amelia and the stars
- **S13 - The Names Aloud** (side) at `town_square`, starts with Elder Ashby, after the ending: six names, read at the Town Hall
- **S07 - The One That Got Away** (side) at `lake`, starts with Walter Brooks: fishing at the lake and the beach
  - summary: Help Daniel identify people and places in an old photograph.
  - unlocked by: (available from the start)
  - completes when: (none listed)
  - rewards: Photo collection and optional history clue.

## 3. Knowledge  (`clues.json`, `items.json`)

### Clue journal

- **Hidden Photograph** (`CLUE-PHOTO-01`) - found at `home` in M04; confidence: uncertain
  - found: A photograph from Arthur's hidden compartment.
  - means: Someone who knows the town's old records may be able to name the people in it.
  - related people: Arthur Hale, Dr. Elias Voss, Margaret Whitmore
  - related clues: CLUE-NOTE-01, CLUE-KEY-01
- **Handwritten Note** (`CLUE-NOTE-01`) - found at `home` in M04; confidence: uncertain
  - found: A note with a date and the words "before the lights go out."
  - means: I don't know yet what the lights refers to.
  - related people: Arthur Hale
  - related clues: CLUE-PHOTO-01
- **Brass Key** (`CLUE-KEY-01`) - found at `home` in M04; confidence: uncertain
  - found: A brass key.
  - means: I don't know yet what this key opens.
  - related people: Arthur Hale
  - related clues: CLUE-PHOTO-01
- **Map Fragment** (`CLUE-MAP-01`) - found at `home` in M04; confidence: uncertain
  - found: A fragment of an old Evervale map.
  - means: Part of the town is missing from it.

### Inventory items

- **personal**
  - Flashlight (`flashlight`)
  - A photo (`photo_box`): A photograph from the box.
  - A pocket watch (`pocket_watch`): A pocket watch with a lily engraved on the case.
  - A doll (`doll_rag`): A worn cloth doll with button eyes and red ribbons in her hair.
- **clues**
  - Hidden Box (`hidden_box`): A strange, handcrafted box concealed beneath the floorboards.
  - A strange key (`key_strange`): An old key with a crescent moon and a star on its head.
- **documents**
  - A letter (`letter_arthur`): A letter from Arthur Hale, October 1991.

## 4. People  (`characters.json`)

### in_person

- **Amelia Bennett** (`amelia_bennett`) - Protagonist; 26; freelance illustrator; home: `home`; missions: all
- **Oliver Bennett** (`oliver_bennett`) - Husband; 28; architect; home: `home`; missions: 15
- **Coco** (`coco`) - Pet; orange tabby cat; home: `home`; missions: 1
- **Charlie** (`charlie`) - Pet; black Labrador; home: `home`; missions: 1
- **Henry Collins** (`henry_collins`) - Cafe owner; 34; home: `cafe`; missions: 
- **George Miller** (`george_miller`) - General store owner; 46; home: `general_store`; missions: 
- **Rose West** (`rose_west`) - Florist assistant; 25; home: `town_square`; missions: 
- **Nora Ellis** (`nora_ellis`) - College student; 21; home: ``; missions: 
- **Margaret Whitmore** (`margaret_whitmore`) - Town librarian; 61; home: `library`; missions: 6
- **Thomas Reed** (`thomas_reed`) - Former lighthouse assistant; 63; home: ``; missions: 19
- **Evelyn Hale** (`evelyn_hale`) - Florist; Arthur's daughter; 29; home: `town_square`; missions: 10, 23
- **Arthur Hale** (`arthur_hale`) - Former lighthouse keeper; 58; home: ``; missions: 23
- **Professor Silas Wren** (`silas_wren`) - Evervale College professor; 48; home: ``; missions: 15, 20
- **Walter Brooks** (`walter_brooks`) - Retired fisherman; 68; home: ``; missions: S07 Fishes at the lake (`LakeSW.tscn`); can be talked to
- **Eleanor Finch** (`eleanor_finch`) - Elderly resident; retired; home: ``; missions: 9
- **Samuel Carter** (`samuel_carter`) - Farmer; 73; home: ``; missions: 16
- **Clara Westwood** (`clara_westwood`) - Temple caretaker; home: ``; missions: 8
- **Daniel Foster** (`daniel_foster`) - Photographer; 31; home: ``; missions: 
- **Dr. Helen Moore** (`dr_helen_moore`) - College historian and lecturer; 39; home: ``; missions: 
- **Lucas Gray** (`lucas_gray`) - Research student, sound engineering; 24; home: ``; missions: 
- **Peter Lawson** (`peter_lawson`) - College security guard; 52; home: ``; missions: 

### history_only

- **Dr. Elias Voss** (`elias_voss`) - Neuroscientist; original lead researcher; home: ``; missions: 
- **Margaret Voss** (`margaret_voss`) - Elias Voss's wife; home: ``; missions: 
- **Edward Price** (`edward_price`) - Laboratory technician; home: ``; missions: 

### events_only

- **The Hollow Witch** (`hollow_witch`) - Folkloric, possibly supernatural figure; home: ``; missions: 

## 5. Cutscenes  (`cutscenes.json`)

- **CS-001 - Arrival in Evervale** - trigger: new_game; System.Object[]s; replayable: True; skippable: True
- **CS-002 - First Step Inside** - trigger: first_home_entry; System.Object[]s; replayable: True; skippable: True
- **CS-003 - Our New Home** - trigger: home_tour_complete; System.Object[]s; replayable: True; skippable: True
- **CS-004 - The Hidden Box** - trigger: floorboard_found; System.Object[]s; replayable: True; skippable: True
- **CS-005 - Margaret Recognises the Photo** - trigger: photo_shown_to_margaret; System.Object[]s; replayable: True; skippable: True
- **CS-006 - Missing Archive Pages** - trigger: archive_mission_complete; System.Object[]s; replayable: True; skippable: True
