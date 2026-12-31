# Evervale - Design Delta (plan, nothing applied yet)

Compares `Evervale_Gameplay_and_Game_Events_Design_Document.docx` ("the design document") with the project as it is.
Decisions below were given by the project owner. Everything else is a proposal.

## Decisions

| # | Decision | Source |
|---|---|---|
| 1 | Oliver is the playable character. Amelia is a companion. | Owner |
| 2 | Evervale stays the current illustrated adventure game. It does not become a life sim. | Owner |
| 3 | The old sci-fi plot and its cast are retired. | Owner |
| 4 | The design document's story is the new canon, with its open canon list still unconfirmed. | Owner, via the document |

Reading of decision 2 (to confirm): the design document's everyday activities (gardening, fishing, foraging, crafting,
seasons, weather) become simple interactions inside the adventure structure. They are not separate simulation systems.
The mystery, evidence, puzzle and quest content is kept in full.

## Retired (removed from active content, not deleted from disk)

- Story: missions M04 to M25 as written (floorboard box, 2:17 AM radio, lab, underground facility, signal, Silas as antagonist).
- Characters: `elias_voss`, `margaret_voss`, `dr_helen_moore`, `lucas_gray`, `peter_lawson`, `edward_price`, and the antagonist
  version of `silas_wren`.
- Characters to rework, not simply drop: `arthur_hale` (becomes historical only), `evelyn_hale` (conflicts with the nameless
  daughter / Hollow Witch), `hollow_witch` (becomes a person).
- Locations without a role: `underground_facility`, `research_lab`, `abandoned_station`, and probably `college` and `lighthouse`.
- Clues: the four `CLUE-*` entries from the floorboard box.
- Night 2:17 AM content (`night_217.json`, its test) and `box_talk.json`, unless reused.

## Kept as it is

Room and transition system, collision and walk-mask data, HUD, map and floor plans, inventory and item viewer, discovery
popup, dialogue and cutscene scaffolding, save system, home pets (Coco, Charlie), the home, town, cafe, library, bookshop,
florist and forest scenes, and the whole headless test harness.

## Old to new mission map

| Old | New |
|---|---|
| M01 A New Beginning | EV-EVT-001 Arrival Opening + EV-MQ-001 A New Home |
| M02 First Steps | Folded into EV-MQ-001 (meet two residents) |
| M03 A Warm Welcome | Optional resident favor (feeds EV-MQ-004) |
| M04 to M25 | Replaced by EV-MQ-002 to EV-MQ-011 |
| S01 to S06 | Review one by one. S02 Forgotten garden and S06 Old photograph may fit EV-MQ-002 and the photos. S04, S05 stay as pet content. All six are built since 29 December 2026 (see TECHNICAL_BASELINE.md) |
| S07 (new, 30 December 2026) | "The One That Got Away", asked for by the owner: fishing at the lake and the beach, with a side quest from Walter, fame for good catches, and a new wager each day afterwards. |
| S08 (new, 30 December 2026) | "One Ladder", the first of the quests in docs/NEW_QUESTS_PLAN.md: a lost ladder and a found one, George and the Townsman. |
| S09 to S13 (new, 30 December 2026) | The other five quests of docs/NEW_QUESTS_PLAN.md: the old mill grinds again, five river plants, Rose's lantern, a night at the camp, and the names read aloud after the ending. The open line of the list is answered, but no name is given for her. |

## Needed that does not exist yet

- Oliver as the player: sprites, animations, dialogue and a save field for the playable character.
- A clock and day cycle (the save has only a `day` counter).
- Evidence journal (cards, inspect state, connection board), fact and theory kept apart.
- Five-photograph puzzle and the identity-connection board; clock, symbol-trail and river-stone puzzles; herbarium arrangement.
- Event director with one-shot guards and a condition grammar; a validator for duplicate IDs and missing dependencies.
- Coco bond (0-100) and hint cooldown.
- New places: community garden and shed, north trail, cabin (study and parlor), old bridge and riverbank, refuge and passage.
- Final dusk encounter, three approach choices, four outcome flags.
- Save schema version bump with migration for old saves.

## Proposed order (follows the design document's own slices)

1. **Foundations:** playable-character switch to Oliver; ID scheme decision; retire old content behind a flag; save migration.
2. **Slice 1:** arrival, EV-MQ-001, EV-MQ-002, EV-EVT-010 (the mud event), first evidence card, save and load.
3. **Slice 2:** evidence journal, shed, EV-MQ-003 to 005, symbol-trail puzzle.
4. **Slice 3:** cabin, five-photo puzzle, clock puzzle.
5. **Slice 4:** bridge and river puzzle, herbarium, identity board, finale and outcome flags.

Each slice gets headless tests (fresh save reaches the trigger, objectives advance once, reload keeps state).

## Still open (from the design document, owner to decide)

Daughter's name and identity; what caused the storm disappearance; whether the woodland phenomenon is magical; what
happens after the finale; whether `EV-*` IDs replace `M01` and `CLUE-*`; fate of `evelyn_hale`.


## World map: Oliver walks the roads (built)

The town map is a road network. Oliver walks only the painted roads, trails and bridges, along the shortest route; there is no teleporting.

- **Road graph.** `data/road_graph.json` (made by `scripts/gen_road_graph.gd` from `assets/map/town_map_roads.png` and the place entrances in `data/locations.json`; run it again after repainting the roads or moving an entrance). Nodes are junctions, road ends and place entrances; edges follow the roads' curves and cost their length. `scripts/road_graph.gd` runs A* on it. Clicks are snapped to the nearest road point, so a route can start and end mid-road.
- **Walking.** A click on a road, on the terrain (walks to the nearest open road point) or on a place's building (walks to its entrance) starts the walk. A new click replaces the walk with a new shortest route from where he stands. Oliver stops at the chosen point. (`scripts/world_map.gd`)
- **Prompts.** Inside a place's `interaction_radius` (default 32 px) the prompt "Enter X" shows; E or Enter goes in. Nothing goes in on its own; a second click on the building while standing at its entrance also goes in.
- **Locks.** `data/road_locks.json` locks the edge (or node) nearest a point until its `unlock_when` conditions hold ("flag:...", "mission_complete:..."; a story event opens a road by setting a flag). Walking toward a locked road says "This path is not accessible yet."; no open route at all does nothing. Places keep `unlock_when` in `data/locations.json` (dimmed, padlock, "not open to you yet"). Both orders are placeholders until the story canon fixes them.
- **`!` markers and map events** (kept from the hub): see `scripts/map_access.gd`, `data/map_events.json`, and `destinations.json` `map_place`.
- **Save/load.** `map_position` is saved when he stops or the map is left, and restored; entering a place clears it so he comes back at the entrance. Unlocked roads and discovered places live in the existing `world_state` flags, completed missions and `discovered_locations`. No separate GameState autoload: `SaveSystem` and `MissionTracker` already do that job.
- **Debug view.** F3 draws road nodes (with ids) and edges, locked roads in red, place triggers, the chosen target and the route (`scripts/map_overlay.gd`).
- **Not built / differences from the brief.** The final map has no Community Garden or Hale Cabin place, so there are no routes to them. A separate realm reached from an inventory item is not built. data/walkmasks/world_map.png and scripts/gen_world_map_mask.py are unused now.
### The final map (installed 2026-12-01)

`assets/map/town_map.webp` is now the final picture (1670x941); the old one, its roads picture and the earlier data are archived in `Evervale_retired_2026-11-24\old_world_map` next to the project. Nothing is locked on this map: no `unlock_when` in `data/locations.json` and no entries in `data/road_locks.json` (the lock system still works when data asks for it).

- **Roads.** `assets/map/town_map_roads.png` is made by `scripts/gen_road_mask.gd` from the picture (grey asphalt found by colour, plus hand-placed strokes for the dirt trail, the stone bridge and three gaps); `data/road_graph.json` by `scripts/gen_road_graph.gd`. Rerun both, in that order, if the picture or a place's entrance changes. The pier on the lake is not a road.
- **Places** (click areas and entrances in `data/locations.json`): Home = the red-roof house with the garden gate (bottom left); Town Square = the plaza and the four shops (Bookstore, Apothecary, Cafe, General Store all open the Town Square); Evervale College = the big building with the spire; Library = the house with the loop road at the top left (it leads to the Library scene); Silas Lab (id orest_cabin, not built yet) = the domed building; Residential Neighbourhood = the six houses on the left; Forest = the dirt trail; Greenhouse; Farm = the barn and the farmhouse; Lake; Riverbank = the stone bridge and river; Lighthouse; Beach; Viewpoint = the gazebo. The Old Temple has no place on this map.
- **Open questions for the owner.** The picture says Apothecary where the game has a Florist shop. Which building is the Library and which is the College was my choice (swap the two names in `locations.json` if wrong). The Lighthouse entrance is on the road below its headland, since no road reaches it. The Abandoned Station, Research Laboratory and Underground Facility are gone from the picture.
### The map redrawn (29 December 2026)

This replaces the picture and the places described under "The final map" above. The input rules below still hold.

- **Picture.** The village painted in the style of the game's own scenes, with paved roads laid out as a grid (straight, with square corners) instead of asphalt streets. `tools/make_town_map.gd` makes `assets/map/town_map.webp` and `assets/map/cabin_found.png` from `docs/art_requests/map/map_grid.png` and `map_a.png`. The village stands clear of the screen's edges (ground added below, forest on the left, sea on the right).
- **Roads.** `scripts/gen_road_mask.gd` now draws every road from strokes traced over the painting (nothing is found by colour); then run `scripts/gen_road_graph.gd`. By the owner's choice there is one road to each place and no loops: no lane beside Home or through the Community Garden, no path round the lake, no dead ends behind Home or among the cottages. So everything from Home goes round by the south road and the crossroads east of the square.
- **The forest keeps its secrets**, as the woodland network does. The map shows trees and the trail going in. The Hale Cabin has `hidden_until` (`visited:woodland_W06`) and `hidden_in` (`forest`) in `data/locations.json`: until Oliver has walked to it, it has no name, picture or path on the map or on the menu's map page, a click there does nothing, and an objective at the cabin points to the Forest. Its trail is a `hidden` entry in `data/road_locks.json`. Once found, its clearing is laid over the trees and it can be walked to. The Old Cave, the Hollow, the deeper woodland places and the Old Temple are never on the map.
- **Every place on the map has a scene** since 29 December 2026: the Farm (Samuel Carter), the Riverbank (nobody), Evervale College (Nora Ellis) and the Residential Neighbourhood (Eleanor Finch, a new villager). The side quests happen there: the Neighbourhood's neglected garden is S02, its four coloured letterboxes are S03. The doors there stay shut.
- **Every place has a scene** since 30 December 2026. The Old Mill, Town Hall, Mountain Trail, School Garden and Campground are not on the town map; each is found by walking on from the scene beside it (Riverbank, Town Square, Viewpoint, College, the lake). Nobody lives there and no mission needs them yet.
- **The Evervale Emporium is open** since 29 December 2026: the fourth shop of the Town Square, kept by George Miller (`scenes/Emporium.tscn`). Nothing can be bought there; the game has no money.

### Map input rules (final)

- Only roads, trails and the bridge are clickable (within a road's width). The buildings, the places' names, the plaza and the forest are not: a click there does nothing.
- A place is entered only at its gate, the entrance marked with a small ring on the road (`zone` in `data/locations.json`): Oliver walks there and goes in by himself the moment the walk ends on it. There is no key to press and no prompt; walking past a gate does not go in, and coming back to the map puts him at the gate without going in again.
- Every place's name is drawn in big bold lettering with a thick outline over its building (`label` in `data/locations.json`, else just above the gate). The old per-place `click` rectangles are gone from the data.