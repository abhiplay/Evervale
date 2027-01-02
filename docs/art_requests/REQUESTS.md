# Image requests: hooded woman, bridge, river stones, memory plants

Eight pictures. For each: attach the reference named, paste the text, and save the result in this folder under the name given. Requests 1 to 4 go in one chat, in order, so that she stays the same person.
A see-through background is best. If the tool cannot make one, a flat pure magenta (#FF00FF) background works too.

## 1. `woman_hooded.png` (attach `ref_portrait_style.png`)
> Character portrait for a 2D illustrated adventure game. Match the attached picture's drawing style only: clean dark outlines, soft painted shading, warm natural colours, head to waist, slightly turned. Do not copy the person. Subject: an original character, an adult woman who looks about thirty, wearing a worn moss-green hooded cloak with the hood UP, a small bronze leaf clasp and faint leaf stitching along the hem of the hood. Dark brown hair showing at the sides, grey-green eyes, a calm, kind, slightly sad face. Plain dark linen dress under the cloak. Portrait format, transparent background, nothing cropped at the top or sides. No text, no scenery.

## 2. `woman_unhooded.png` (same chat, no attachment)
> The same woman, same style, same cloak, same pose and size, but with the hood DOWN on her shoulders. Long dark brown hair, loosely tied, and a small warm smile. Transparent background. No text.

## 3. `woman_standing.png` (same chat, attach `ref_figure_style.png`)
> The same woman as a small full-body game figure, matching the attached figure's proportions, viewing angle and simple shading. Two poses side by side with a wide gap, the same height, feet on the same line: left with the hood UP, right with the hood DOWN. Standing still, facing the viewer, arms relaxed, the cloak reaching her ankles, simple brown boots. Whole body visible. Transparent background, no shadow, no text.

## 4. `woman_seated.png` (same chat)
> The same small full-body figure with the hood DOWN, sitting on the ground with her legs folded to one side and her hands in her lap, seen from the same angle. Whole body visible. Transparent background, no shadow, no text.

## 5. `bridge_broken.png` (new chat, attach `ref_bridge.png`)
> Edit this picture. The middle of the wooden bridge deck has collapsed: remove the planks and the near railing between the left and right railing posts, leaving snapped, splintered plank ends on both sides, so that the rushing stream shows in shadow through the gap. Keep the far railing. Keep everything else exactly as it is: same framing, viewing angle, size, light, colours, rocks, path and plants. Square, same size as the original. No text.

## 6. `loose_planks.png` (same chat)
> Three loose, broken planks from this same bridge, as separate objects with wide gaps between them, seen from above at the same angle, wet and mossy with splintered ends. Same wood and light. Transparent background, no text.

## 7. `river_stones.png` (new chat, attach `ref_river_bank.png`)
> Three separate flat river stones in a row with wide gaps, for placing on the river bank in the attached picture. Match its painted style, grey stone, moss and soft light, seen from above at the same angle. Each has one simple symbol carved deeply and clearly into its face, weathered, with a little moss in the grooves: the left stone a crescent moon, the middle stone a single leaf, the right stone one curling wave. Each symbol must be readable at a very small size. Transparent background, no other marks, no text.

## 8. `memory_plants.png` (same chat)
> Five separate small wild plants in one row with wide gaps, equal heights, whole plants including the base, seen from the same slightly raised angle, in the same painted style as the attached river bank. From left to right: (1) amber-orange button flowers on short stems with thick, reddish-brown roots curling above the soil; (2) heart-shaped leaves and pink heart-shaped flowers, always growing in pairs; (3) arching stems hung with a veil of small, deep red drooping flowers; (4) white flowers with clear, glass-like petals and pale yellow centres; (5) a pale golden lily whose hanging bloom is shaped like a small lit lantern. Each must have a clearly different outline and colour. Transparent background, no pots, no text.

## Checks before use
Real transparency, no text or signature, the same face in 1 to 4, and the bridge picture still lines up with the original. Provenance for every file: made with ChatGPT image generation on the owner's account. The owner answers Steam's AI-content question from this.

## Status, 2026-12-28
All eight were made on chatgpt.com in three chats: "Create Character Portrait" (1 to 4), "Bridge Collapse Edit" (5 and 6) and "Create River Stones Image" (7 and 8). All saved in this folder on 28 December 2026.
The downloads of 1 (hood up) and 7 (stones) have a painted checker background that must be cut away; 2, 3, 4 and 8 have real transparency; 6 is unchecked.

## The hooded woman's walk (eight directions)

Made with ChatGPT on the owner's account, chat "Create Walking Sprite Sheet", 28 December 2026. One sheet of 8 frames per
direction. West, south-west and north-west are mirrors of the east sheets, as for Evelyn. Cut with
`tools/cut_walk_sheet.gd` (cells of 300x667, feet on row 640).

| Direction | Tries | Why it was redone | Saved in `walk/sheets/` |
|---|---|---|---|
| south | 2 | the same foot led both steps | yes |
| east | 2 | near arm forward in both strides, figures touching | yes |
| south_east | 3 | same foot led both steps; then boots of frames 6 to 8 pointed at the viewer (owner's remark) | yes |
| north | 1 | | yes |
| north_east | 1 | | yes |

In the game: `data/hooded_woman_animations.json` (hood up, `scripts/finale.gd`), and `assets/characters/hooded_woman/`
`standing_unhooded.png` (`scripts/lantern_evening.gd`) and `seated_unhooded.png` (`scripts/ending_sequence.gd`), both cut from the
pictures here. All are AI-generated (ChatGPT, owner's account): answer Steam's AI question accordingly.
`walk/preview.html` plays all eight walks. The two portraits are saved here but not yet in the game.
The broken bridge, planks, stones and plants are cut by `tools/cut_props.gd` into `assets/environments/woodland/props/`.

## The coast and the lake, seen from above (28 December 2026)

All are a top-down view (the camera almost straight down). The places follow the town map; the light and materials come from the first lighthouse picture.
The chats are in the owner's "Game" project in ChatGPT, where new art requests go from now on.

| Picture | In the game as | Scene |
|---|---|---|
| `lighthouse/lighthouse_topdown.png` | `assets/environments/lighthouse_front.png` | `scenes/LighthouseFront.tscn` |
| `beach/beach_topdown.png` | `assets/environments/beach.png` | `scenes/Beach.tscn` |
| `viewpoint/viewpoint_topdown.png` | `assets/environments/viewpoint.png` | `scenes/Viewpoint.tscn` |
| `farm/farm_topdown.png` | `assets/environments/farm.png` | `scenes/Farm.tscn` |
| `riverbank/riverbank_topdown.png` | `assets/environments/riverbank.png` | `scenes/Riverbank.tscn` |
| `college/college_topdown.png` | `assets/environments/college.png` | `scenes/College.tscn` |
| `neighbourhood/neighbourhood_topdown.png` | `assets/environments/neighbourhood.png` | `scenes/Neighbourhood.tscn` |
| `lake/lake_ne.png` | `assets/environments/lake_ne.png` | `scenes/Lake.tscn` |
| `lake/lake_nw.png` | `assets/environments/lake_nw.png` | `scenes/LakeNW.tscn` |
| `lake/lake_sw.png` | `assets/environments/lake_sw.png` | `scenes/LakeSW.tscn` |
| `lake/lake_se.png` | `assets/environments/lake_se.png` | `scenes/LakeSE.tscn` |

Each is sized to 1600x900. Walkable outlines: `data/lighthouse_front_collision.json`, `data/beach_collision.json`, `data/viewpoint_collision.json`, `data/lake_ne_collision.json`, `data/lake_nw_collision.json`, `data/lake_sw_collision.json`, `data/lake_se_collision.json`. Moving sea: `data/water_areas.json`.
`lighthouse/lighthouse_cove.png` is the earlier angled version, not used in the game. `lighthouse/ref_layout.png` is the old placeholder.

The lake is four blocks. `lake/lake_plan.png` is the whole lake in one picture; its quarters (`plan_*.png`) were repainted one by one, so the path and the shore meet at the seams. `lake/lake_topdown.png` is the earlier one-screen lake, not used.

The water in these pictures is moved by the game (`shaders/flowing_water.gdshader`, settings per picture under "look" in `data/water_areas.json`): "swell" and "glints" for the lake and the sea, "surf" and "wash" for the waves that run up the sand.

## Walter Brooks, the fisherman (28 December 2026)

His sprite sheet was replaced on 30 December 2026: see Fishing below. His portraits are still these.

He sits on the bench in the lake's south-west block with his back to us, facing the lake. Made with ChatGPT; cut by `tools/cut_green_sheet.gd`.

| Original (`docs/art_requests/fisherman/`) | In the game | Used by |
|---|---|---|
| `walter_sprite_sheet.png` (8 frames, seen from behind) | `assets/characters/walter/fishing.png`, `data/walter_fishing.json` | `scripts/angler.gd` |
| `walter_portrait_sheet.png` (neutral, smile, thinking, talking) | `assets/portraits/walter/` | `scripts/scene_dialogue.gd` |

`walter_side_view_unused.png` is the first version, seen from the side; not used. The fishing line, the float and its rings are drawn by `scripts/angler.gd`. His words are in `data/people.json` (`talk`, `talk_again`).

## The whole cast in one style (29 December 2026)

Every walking figure was repainted with ChatGPT in the drawing style of the hooded woman (thin dark outline, flat colour, soft shading, adult proportions) and seen from a little above, like Elder Ashby. Each step of each walk was looked at: legs alternate, the arm opposite the leg swings forward, two arms.

- Sheets: `cast/sheets/`. How each one is cut: `cast/sheets/CUTS.txt` (tool: `tools/cut_walk_rows.gd`). The people they were drawn from: `cast/people/`. Pose guides: `cast/walk/`.
- Leads (`assets/characters/oliver`, `amelia`, `evelyn`, `hooded_woman`): eight directions, frames of 400 x 667, feet on row 641; a standing pose per direction in `idle/`.
- Townspeople (`assets/characters/npcs/<name>_walk.png`, `_stand.png`, `_idle.png`): four directions, cells of 291 x 291: `henry_collins`, `rose_west`, `townsman`, `townswoman`, `cafe_guest_1`, `cafe_guest_2`, `bookshop_browser`, `florist_customer`, `library_reader_1`, `library_reader_2`, `ashby`.
- Elder Ashby has all eight steps painted in every view, so his cane stays in one hand (guides `cast/walk/poses_cane_*.png`, sheets `elder_ashby_walk_*.png`; step 4 of the back view comes from an earlier painting of the same sheet). He has the walk but still stands in place in the Town Square (no "wander" in `data/people.json`).
- Steps 8, 1, 2 and 3 of the front and back views are mirrored from 4 to 7. West is a mirror of east.
- The cutter gives every figure the same lift in brightness, contrast and colour (`GRADE`), so they stand out in the vivid scenes.
- Do not turn on mipmaps for these pictures: they wash out the outlines at the size the figures are drawn.
- No longer used by any scene, and kept only on the owner's computer (git ignores them): the licensed sheets in `assets/characters/npcs/` (`henry`, `cafe_*`, `bookshop_*`, `florist_*`, `library_*`), the earlier `rose`, `elder_ashby`, `town_*` sheets, and the leads' loose `frame_NN.png` files.

## Charlie, the black Labrador (29 December 2026)

Painted with ChatGPT in the style of the cast: charcoal-black coat, grey muzzle, white star on the chest, red-brown collar with a brass tag.

- Sheets: `pets/sheets/charlie_design.png` (five standing views), `_rest.png` (tail thumps, blink, belly rub, sitting), `_side.png`, `_front.png`, `_back.png` (eight steps each). Pose guides: `pets/walk/`, drawn by `tools/dog_pose_guide.mjs`.
- The side walk was repainted, as the near front leg never lifted: `_side_1_to_4.png`, `_side_3.png`, `_side_5_and_6.png` and `_side_5_to_8.png` hold the paintings, and `tools/join_dog_side.gd` puts the best of each step into `_side.png`.
- Cut with `godot --headless --path . -s res://tools/cut_pet.gd -- charlie 170` into `assets/characters/charlie/`. The game turns the east walk round for west.
- `_nose.png`: sniffing (3), head up, digging (3), sitting. Attached: his standing and walking pictures. Cut with `tools/cut_pet.gd -- charlie 170 nose` into `nose.png`.
- In the house he lies down, and rolls over when his petting line is closed. The walk, standing and sitting pictures are ready but no scene uses them yet, apart from the character preview.

## Items, props and papers (29 December 2026)
Painted in the ChatGPT project, each on flat green, with our own pictures attached for the style. The sheets are in `items/` and are cut with `tools/cut_items.gd`.

| Sheet | Attached | Becomes |
|---|---|---|
| `icons_tools.png` (4 x 2) | `ref_icons.png` | clearing_tool, miners_tool, machete, fishing_rod, lantern, trail_cache_key, cabinet_key, locket in `assets/items/` (icons, nogreen) |
| `icons_papers.png` (3 x 2) | `ref_icons.png` | silas_notebook, child_drawing, specimen_list, soil_token, coco_slip, seed_packet_old (icons) |
| `props_garden.png` (3 x 2) | `ref_props.png` | lantern_lit:120, garden_tray:102, garden_bed:64, pressing_stand:180, pressing_stand_paper:180, wall_hollow:104 in `assets/environments/woodland/props/` |
| `props_cabin.png` (3 x 1) | `ref_cabin.png` | wall_clock:104, frame_small:52, frame_square:90 in `assets/cabin/props/` (nogreen) |
| `locket_open.png`, `child_drawing_large.png`, `plant_list.png`, `letter_last.png`, `half_map.png` | the sheets above, `ref_plants.png`, `letter_unsent.png` | the close-ups in `assets/items/` |
| `../woman_hooded.png` | | `assets/portraits/hooded_woman/neutral.png` (portrait, 720 high) |

## Portraits (29 December 2026)
Every speaker repainted in the style of the hooded woman. The request is `portraits/prompt.mjs`; attached was the board `portraits/ref_<who>.png` (the hooded woman for the style, the earlier portrait and the walking figure for the person). `ref_family.png` has the drawn family photograph, for Arthur's wife and daughter.

- `<who>_1.png` (4 x 2): neutral, smile, happy, laughing, surprised, thinking, worried, sad.
- `<who>_2.png` of Oliver, Amelia, Evelyn (4 x 2): angry, confused, determined, scared, talk_01 to talk_04. Of the others (4 x 1): talk_02, gesture, warm, wince; Elder Ashby's has a fifth, a clearer smile.
- `hale_mother_1.png`: neutral, smile, talk_02, sad. `hale_daughter_1.png`: neutral, smile, talk_02, worried.
- Cut with `tools/cut_portraits.gd` (its first lines show how): the head stays at one place in all pictures of a person, and the second sheet gets the colours of the first.
- Everyone looks to the right. The dialogue stage turns round whoever stands on the right (Amelia).

## Coco, the orange cat (29 December 2026)
Redrawn in the style of Charlie (`pets/ref_cat.png` was attached): `pets/cat_sit.png` (eight frames), `cat_walk.png` (side, front, back: standing and four steps), `cat_side.png` (the side walk again, with the legs changing over). Cut with `tools/cut_cat.gd` into `assets/characters/coco_walk/` and `coco_sit.png`. West is east turned round; half of the front and back steps have their legs turned round. She is 0.32 of Oliver's height. `coco-idle.png` is no longer used by the game.

## Charlie's Discovery (29 December 2026)
`items/props_beach.png` (3 x 2, a piece of `beach.png` was attached): a patch of sand, a hole, the hole with the boat, a paw print, the toy boat, swept sand. Cut with `tools/cut_items.gd` into `assets/environments/beach/` (props, 80 and 122 high) and `assets/items/toy_boat.png` (icon; green specks on the sail were painted out afterwards). The paw prints in the game are drawn in code.

## The town map (29 December 2026)
A board of nine of the game's own scenes was attached. `map/map_a.png`: the village from above in the scenes' style. `map/map_b.png`: the same as a storybook map on old paper (not used). `map/map_c.png`: `map_a` with the cabin, the cave and the temple taken out, and the college and barn paths joined up. `map/map_wide.png`: `map_c` with ground added below and at both sides, so the village stands clear of the edges. `map/map_grid.png`: `map_wide` with straight roads in place of the lanes, painted over a plan drawn on it in red (`map_grid_plan.png`); this is the map. `tools/make_town_map.gd` paints grass over the small lanes it left among the cottages. The cabin's clearing is cut from `map_a`.

## Birds (29 December 2026)
`birds/birds_sheet.png` (4 x 3, `beach.png` was attached): a gull and a swallow in flight from straight above, four steps of a wing beat each, and the gull on the ground: standing, preening, pecking, stepping. Cut with `tools/cut_birds.gd` into `assets/characters/birds/`; the town map has its own small strips.

## Farm, Riverbank, College, Neighbourhood and three villagers (29 December 2026)
The four places are painted from above like the coast. `<place>/<place>_first.png` is the first version, not used: its doors were lower than the people (and the riverbank had a path that led nowhere).
Samuel Carter, Nora Ellis and Eleanor Finch: `cast/sheets/<who>_stand.png` (cut into `assets/characters/npcs/`) and `portraits/<who>_1.png` (4 x 1): neutral, smile, talk_02, thinking.

## The side quests (29 December 2026)
`items/quest_items.png` (4 x 3 on magenta, because of the leaves; cut with `tools/cut_items.gd ... magenta`): icons in `assets/items/`, props in `assets/environments/quests/`. The folded blanket is not used. `items/old_photograph.png`: the photograph of S06.
Daniel Foster: `cast/sheets/daniel_stand.png` and `portraits/daniel_1.png`, like the villagers before him.

## The Emporium (29 December 2026)
`emporium/emporium.png`: the shop inside, painted from `florist_interior.webp` so that walls and doorway are the same. George Miller: `cast/sheets/george_stand.png` and `portraits/george_1.png`, like the villagers before him.

## Library rooms and trail pieces (30 December 2026)
`library/lounge.png`, `library/study.png`, `library/archive.png`: painted from `right_wing_open.webp`, so walls and light are the same; used as WebP in `assets/environments/library/`. `items/trail_pieces.png` (flat magenta): the root hollow, shut and open, and the folded letter are used; the three bark carvings are not, because the carvings are already painted into W03, W04 and W05.

## Amelia at home (30 December 2026)
In `cast/home/`, painted from `cast/sheets/amelia_stand.png`: `amelia_home_1.png` (mixing, watering, sweeping) and `amelia_home_2.png` (sketching, planting, flowers), two pictures each on flat magenta; `amelia_night.png` (night dress, five views on flat green, cut with `cut_walk_rows.gd -- stand ... amelia_night`); `bed_asleep.png`, painted over `ref_bed.png`. Cut with `tools/cut_home_poses.gd`.

## Fishing (30 December 2026)
In `fishing/`: `walter_bench.png` (Walter on a bench, four poses; the bench is cut away, he sits on the one in the scene) and `oliver_fishing.png` (casting, waiting, pulling, from the side and from behind) on flat green, cut by `tools/cut_fishing.gd`; `fish_sheet.png` (12 kinds, `assets/items/fish/`) and `fishing_items.png` (rod, fish book, carved fish; the landing net is not used) on flat magenta, cut by `tools/cut_items.gd`. The sounds in `assets/audio/fishing/` are made by `tools/make_sounds.mjs`.

## Places beside other scenes, cleared forest, small pieces (30 December 2026)
`places/`: `old_mill.png`, `town_hall.png`, `mountain_trail.png`, `school_garden.png`, `campground.png`, painted from above like the coast scenes (1600 x 900 in the game, `assets/environments/`).
`woodland/`: `w04_cleared.png`, `w05_open.png`, `w16_cleared.png`, each an edit of the scene's own picture. Of W04 and W05 only the changed part is used, soft at its edge; W16 is used whole. The W04 picture was one pixel narrower than the others: its last column is there twice now.
`ui/ui_pieces.png` (puzzle tiles, menu gold) and `ui/small_props.png` (4 x 2 on flat magenta), cut with `tools/cut_items.gd -- boxes` (the basket with `props ... magenta`, because its lavender is purple). The two lanterns are not used.

## The four darker scenes, brightened (30 December 2026)
Home garden, Community Garden, cave entrance and temple courtyard: no new paintings. `tools/brighten.gd` lifts the scene picture, its cut-outs (`assets/environments/layers/<scene>/`) and the loose garden pieces alike, so nothing shows a seam. The pictures as they were are in git (commit 59fc6fe); start from those, never from the brightened ones. A cut-out added to one of these scenes later is cut from the bright picture and needs nothing.

## The workbench by the garden shed (30 December 2026)
`assets/environments/garden/shed_bench.png`: no new painting. `tools/make_shed_bench.gd` puts it together from the radio table of the living room (without the radio, in weathered wood), the journal, the family photograph and the hearthroot, faded, on a sheet of the old paper.

## One Ladder (30 December 2026)
`ui/ladder_sweets.png` (a ladder and a bag of sweets on flat magenta), cut with `tools/cut_items.gd -- boxes`: `assets/environments/quests/ladder.png`, `assets/items/ladder.png`, `assets/items/sweets.png`. A pink fleck on the fourth rung was filled with the grain beside it.

`quests/quest_items.png`, `quest_mill_plants.png`, `quest_heron.png`, `quest_campfire_pair.png` (flat magenta, drawn with ChatGPT for S09 to S13), cut with `tools/cut_items.gd -- boxes`: the things in `assets/items/`, the plants, heron, camera, lantern and the pair by the fire in `assets/environments/quests/`, the four mill tiles in `assets/ui/puzzle/mill_*.png`.

## The library in the coast's style (30 December 2026)
Every library room is being repainted like the Viewpoint, Lighthouse and Beach (steep camera, worn stone, daylight), and at 16:9 (1600x900) like every screen. `library/new/ref_style.png` (those three scenes) and `library/new/ref_layout_main_hall.png` (the old hall) were attached.
`library/new/main_hall_16x9.png`: the Main Reading Hall, in the game as `assets/environments/library/main_hall.webp`. Its furniture is part of the picture; the pieces Oliver can stand behind are cut from it (`LibraryMainHall` in `data/scene_layers.json`). The old cut-outs in `library/furniture/` for this room (shelves, tables, turning globe) are no longer used.
The other seven rooms were painted the same day with `main_hall_16x9.png` attached: `library/new/reception_16x9.png`, `lounge_16x9.png`, `study_16x9.png`, `archive_16x9.png`, `balcony_16x9.png`, `restricted_16x9.png` (kept dark), `right_wing_locked_16x9.png` and `right_wing_open_16x9.png`. In the game the open wing is the locked painting with only the gateway taken from the open one, so nothing else moves when the gate opens. Each room's cut-outs are in `data/scene_layers.json`; the Restricted Section needs none.

## Forest Edge and the Cave Entrance in the forest's style (30 December 2026)
Both were still in the older style (separate round trees, one very dark, one yellow-orange). Repainted with `forest_fix/ref_style.png` (Woodland Entrance and Old Stone Circle, for the style) and the old picture (`ref_layout_edge.png`, `ref_layout_cave.png`, for the paths) attached. Results: `forest_fix/forest_edge.png` and `forest_fix/cave_entrance.png`, in the game as `assets/environments/forest.webp` and `cave_entrance.webp`. The paths and exits are where they were. `forest_odd_ones.png` compares the old pictures with the forest.

The same day three forest pictures were recoloured in place, without repainting: the Mossy Clearing grass (W05, less yellow), the Fishermans Rest water (W13, less teal) and the boulder pile of the Ancient Watchpoint (less yellow). The rule is in `forest_fix/recolour.gd.txt`; it was applied to the pictures and their cut-out pieces alike. Do not run it twice.

## Eye-level pictures behind conversations (31 December 2026)
`dialogue/`: 26 pictures drawn with ChatGPT on the owner's account, all in one chat ("Create Town Square Image", in the Game project), each with the area's own top-down picture attached. The rules given: seen at standing eye height, 16:9, calm open lower third for the words, nobody in the picture, no writing. The camp was drawn twice, because the first was seen from above.
In the game at 1600 x 900 in `assets/environments/backdrops/`, listed in `data/dialogue_backdrops.json`. `woodland.webp` is the left part of `dialogue/forest.png`, without the carved stump, for the forest places with no picture of their own. The Library's three (`assets/environments/library/backdrops/`) were there before.
The house before the furniture (`home_living_room_empty`, `home_kitchen_empty`, `bedroom_empty`): the same day and chat, edits of the furnished pictures with the furniture taken out, so the rooms are the same.

## The opening film (31 December 2026)
`opening/`: nine pictures drawn with ChatGPT on the owner's account, all in one chat ("Painted Town Sunset Picture", in the Game project). Attached: the town map for `hill`, a sheet of Amelia, Oliver and Coco made from their own portraits and figures for `car`, `couple_back` and `couple_front`, the conversation picture of the house for `gate`. The layers are on flat magenta and cut with `tools/cut_film.gd` into `assets/cutscenes/opening/`; from `couple_front_blink` only the closed eyes are used, and the fence of `roadside` is not used. The house of the last shot is `assets/environments/backdrops/home_garden.webp`.

## Opening film, after the owner's storyboard (31 December 2026)

Painted in the owner's ChatGPT project, one chat, from the owner's own storyboard frames. Originals: `docs/art_requests/opening_story/`; in the game:
`assets/cutscenes/story/`, each with a map of near and far from `tools/make_story_maps.gd`.

- Done: city, ask, hopeful, relief, sure, pets, parked. To repaint: parked (the hand on the wheel).
- The requests for the rest, with the owner's choice of the game's own house: `opening_story/NEXT_REQUESTS.md`.
- To paint: country (the car on the mountain road), sign (the welcome sign, its board left blank: the game writes the name), valley (the town from
  above), arrive (the car turns in at the game's own house), home (the couple, the dog and the cat before the house).

## Professor Silas Wren (1 January 2027)

- Walking sheets: `cast/sheets/silas_pair_front_back.png` and `silas_side.png`, repaints of Henry's sheets with Silas's portrait beside them. Cut as in `cast/sheets/CUTS.txt`.
- The third photograph: `items/ph03_silas.png` as painted, `items/ph03_cut.png` cut out (in the game as `ph03_front.png`). Its back is the old one with the words written on by us.

## The tall figure of the woods (1 January 2027)

Painted in the ChatGPT project, with our own `woman_hooded.png` attached for the drawing style only, on a real transparent background. The pictures are in `spirit/` and are cut with `tools/cut_spirit.gd`.

1. `poses.png`: the same spirit twice, standing and reaching out one arm: near-black bark and roots, moss on the shoulders, a crown of bare branches, two pale eyes, no mouth, the lower body trailing into roots.
2. `close_up.png`: the same from the waist up, one twig-fingered hand raised as if calling somebody closer.

## The older places repainted, and the professor's study (2 January 2027)

Painted in the ChatGPT project. Each old picture was attached and asked for again with every wall, path, bed, tree and piece of furniture in the same place, and only the light and the finish changed: warm late sun, deep clean colour and fine detail, as at the Viewpoint, the Beach and the Lighthouse. The old pictures (`old_*`) and the new ones (`new_*`) are in `repaint/`.

- In the game: Ancient Garden (W20), Hale Cabin outside (W06) and inside, home garden, temple yard and hall, Community Garden. The home garden and the temple hall were sent with plain edges added to make them 16:9 (`wide_*`), and those edges were cut off again.
- Made again from the new pictures: every cut-out (`tools/reach_map.gd`, `tools/cut_layers.gd`), the overgrowth of W06 and W20 (`tools/draw_overgrowth.gd`), the ground round the shed (`tools/draw_shed.gd`), the floor over the temple's hidden stairs, the little map pictures and the objective photographs. Walls and walkable ground are as before.
- `repaint/silas_study.png`: a new room, a botany professor's study at sunset seen from above: plant drawers, a big map with one place ringed in red, an armchair at the window, a desk with an open field book, a picture frame turned away, a basket of torn letters, a coat stand and a trunk; nobody in it.
