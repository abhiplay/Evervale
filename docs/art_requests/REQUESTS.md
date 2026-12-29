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
| `lake/lake_ne.png` | `assets/environments/lake_ne.png` | `scenes/Lake.tscn` |
| `lake/lake_nw.png` | `assets/environments/lake_nw.png` | `scenes/LakeNW.tscn` |
| `lake/lake_sw.png` | `assets/environments/lake_sw.png` | `scenes/LakeSW.tscn` |
| `lake/lake_se.png` | `assets/environments/lake_se.png` | `scenes/LakeSE.tscn` |

Each is sized to 1600x900. Walkable outlines: `data/lighthouse_front_collision.json`, `data/beach_collision.json`, `data/viewpoint_collision.json`, `data/lake_ne_collision.json`, `data/lake_nw_collision.json`, `data/lake_sw_collision.json`, `data/lake_se_collision.json`. Moving sea: `data/water_areas.json`.
`lighthouse/lighthouse_cove.png` is the earlier angled version, not used in the game. `lighthouse/ref_layout.png` is the old placeholder.

The lake is four blocks. `lake/lake_plan.png` is the whole lake in one picture; its quarters (`plan_*.png`) were repainted one by one, so the path and the shore meet at the seams. `lake/lake_topdown.png` is the earlier one-screen lake, not used.

The water in these pictures is moved by the game (`shaders/flowing_water.gdshader`, settings per picture under "look" in `data/water_areas.json`): "swell" and "glints" for the lake and the sea, "surf" and "wash" for the waves that run up the sand.

## Walter Brooks, the fisherman (28 December 2026)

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
