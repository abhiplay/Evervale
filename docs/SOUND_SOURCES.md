# Where the sounds come from

Downloaded recordings. All but the pickup are public domain or CC0 on Wikimedia Commons, which asks for no credit; checked on 31 December 2026. `tools/cut_sounds.mjs` cuts them and `tools/pack_sounds.gd` packs them into `assets/audio/world/`.

| Recording | Licence | By | Heard as |
|---|---|---|---|
| [Forêt (Joseph SARDIN).wav](https://commons.wikimedia.org/wiki/File:For%C3%AAt_(Joseph_SARDIN).wav) | CC0 | Joseph SARDIN | Birds: woods, gardens, town |
| [Joseph SARDIN - Vent.ogg](https://commons.wikimedia.org/wiki/File:Joseph_SARDIN_-_Vent.ogg) | CC0 | Joseph SARDIN | Wind: deep woods, cave, cliff |
| [Country night noise.ogg](https://commons.wikimedia.org/wiki/File:Country_night_noise.ogg) | Public domain | hc | Insects: evenings |
| [Shallow small river with stony riverbed.ogg](https://commons.wikimedia.org/wiki/File:Shallow_small_river_with_stony_riverbed.ogg) | Public domain | stephan | River and streams |
| [Wasser Marsch.ogg](https://commons.wikimedia.org/wiki/File:Wasser_Marsch.ogg) | Public domain | Hastdutoene | Mountain Trail |
| [Fountain in toulouse.ogg](https://commons.wikimedia.org/wiki/File:Fountain_in_toulouse.ogg) | Public domain | aldor | Town Hall |
| [DenisChardonnet - Vagues et Sternes.ogg](https://commons.wikimedia.org/wiki/File:DenisChardonnet_-_Vagues_et_Sternes.ogg) | CC0 | DenisChardonnet | Beach, lighthouse, viewpoint, lake (quieter) |
| [Zwischen den Wasserrädern.ogg](https://commons.wikimedia.org/wiki/File:Zwischen_den_Wasserr%C3%A4dern.ogg) | Public domain | Hastdutoene | Mill wheel |
| [Cafe ambiance.ogg](https://commons.wikimedia.org/wiki/File:Cafe_ambiance.ogg) | CC0 | Marble Toast | Cafe |
| [Dry grass burning in open fireplace.ogg](https://commons.wikimedia.org/wiki/File:Dry_grass_burning_in_open_fireplace.ogg) | Public domain | ezwa | Campfire, stove, fireplace |
| [Clock ticking.ogg](https://commons.wikimedia.org/wiki/File:Clock_ticking.ogg) | Public domain | natalie | Cottage, library, bookstore |
| [Joseph SARDIN - Chouette hulotte 2.ogg](https://commons.wikimedia.org/wiki/File:Joseph_SARDIN_-_Chouette_hulotte_2.ogg) | CC0 | Joseph SARDIN | Owls in the deep woods |
| [Gull 2.ogg](https://commons.wikimedia.org/wiki/File:Gull_2.ogg) | Public domain | avphillips | Gulls on the coast |
| [Chickens demanding food.ogg](https://commons.wikimedia.org/wiki/File:Chickens_demanding_food.ogg) | Public domain | alys | Farm |
| [Sheep bleating.ogg](https://commons.wikimedia.org/wiki/File:Sheep_bleating.ogg) | Public domain | earthcalling | Farm |
| [Coq qui chante (DenisChardonnet).wav](https://commons.wikimedia.org/wiki/File:Coq_qui_chante_(DenisChardonnet).wav) | CC0 | DenisChardonnet | Farm |
| [Sound of church bells and birds.oga](https://commons.wikimedia.org/wiki/File:Sound_of_church_bells_and_birds.oga) | Public domain | lezer | Church bell, Town Square |
| [Meow of a Siamese cat - freemaster2.wav](https://commons.wikimedia.org/wiki/File:Meow_of_a_Siamese_cat_-_freemaster2.wav) | CC0 | freemaster2 | Coco |
| [Purr (10 sec loopable).ogg](https://commons.wikimedia.org/wiki/File:Purr_(10_sec_loopable).ogg) | Public domain | Insanejeff at English Wikipedia | Coco |
| [Lisa talking.ogg](https://commons.wikimedia.org/wiki/File:Lisa_talking.ogg) | Public domain | Jono0221 | Charlie's bark |
| [Squeaky door.ogg](https://commons.wikimedia.org/wiki/File:Squeaky_door.ogg) | Public domain | leonmire | Doors; the front door closing |
| [Door handle creaking.ogg](https://commons.wikimedia.org/wiki/File:Door_handle_creaking.ogg) | Public domain | stephan | Doors; the front door opening |
| [Springlocked cellar door.ogg](https://commons.wikimedia.org/wiki/File:Springlocked_cellar_door.ogg) | Public domain | stephan | A lock that opens |
| [Holga shuttersound.ogg](https://commons.wikimedia.org/wiki/File:Holga_shuttersound.ogg) | Public domain | Doitashimashite at Dutch Wikipedia | Daniel's camera |
| [Hitting wooden pole.ogg](https://commons.wikimedia.org/wiki/File:Hitting_wooden_pole.ogg) | Public domain | stephan | Steps on wood; mending the bridge |
| [Grinding and tapping ro.ogg](https://commons.wikimedia.org/wiki/File:Grinding_and_tapping_ro.ogg) | Public domain | stilgar | The stone door under the temple |
| [Im Getriebekeller.ogg](https://commons.wikimedia.org/wiki/File:Im_Getriebekeller.ogg) | Public domain | Hastdutoene | Setting the mill going |
| [Joseph Sardin - Pas dans les feuilles.ogg](https://commons.wikimedia.org/wiki/File:Joseph_Sardin_-_Pas_dans_les_feuilles.ogg) | CC0 | Joseph Sardin | Steps on leaves and grass |

The pickup (`assets/audio/ui/pickup.wav`) is `object pick up.mp3`, downloaded from Pixabay by the project owner on 30 December 2026 (Pixabay Content License). Its page and maker are not written down yet.

The cow on the Farm (`cow_1`, `cow_2`) was made with ElevenLabs Sound Effects (v3) in the project owner's account on 1 January 2027, asked for as a single calm dairy cow moo. Free plan, so the same limit as the voices below: no commercial licence.

Made the same way, on the same day and with the same limit: `woodpecker`, `frog`, `duck`, `foghorn`, `drip` (now and then, in `calls`), and `match` (Rose's lantern), `slash` (the thorns at W16), `pick` (the boulders at W10), `ladder`, `page` (the journal in the shed) and `letterbox` (the lost postcards), which belong to `flags` of `data/scene_sounds.json` (the match: `change_sound` of its step in `data/side_quests.json`, as the light appears).

Made in code, not recorded: the shop bell, the steps on stone, the moving boxes and the spoons at supper (`tools/cut_sounds.mjs`); the menus, puzzles, a finished mission, fishing, pouring and digging (`tools/make_sounds.mjs`); the music (`tools/compose_music.mjs`); the car of the opening film (`tools/compose_engine.mjs`).

Voices (`assets/audio/voices/`): made with ElevenLabs (model Eleven v4, text to speech) in the project owner's account on 1 January 2027, on the **Free plan, which has no commercial licence**: before the game is sold, make them again on a paid plan or check the terms. Evelyn is the voice "Lauren - Friendly, Comforting and Soft" (`evelyn_welcome.mp3` was made by the owner), Amelia is "Jessica - Playful, Bright, Warm", Oliver is "Will - Relaxed Optimist". Stability 50, similarity 75; the feeling is given by tags in the text, as in `[uneasy] Who were the Hales? [whispering] And who is that woman in the hood?`. All are levelled to about -23 LUFS. Only important story lines have a voice; everyday talk stays as text. For a new voice, copy the recording there, run
`node tools/make_lip_track.mjs <recording> data/voices/<name>.json`, and give the line `"voice": "<name>"`.

The big scenes (2 January 2027), the same way and on the same plan: Silas is "George - Warm, Captivating Storyteller" (`silas_*`, the confession and lantern evening), the hooded woman is "Lily - Velvety Actress" (`her_*`, the old garden and the last words of the ending). `false_*` is Amelia's voice with a lower copy under it and an echo, made with ffmpeg. All are levelled to about -23 LUFS.

`assets/audio/saw.wav` (the fallen trunk) is made in `tools/compose_saw.mjs`.

`assets/audio/suspense.wav` (the woman at the shed) is composed in `tools/compose_suspense.mjs`, with the instruments of the music. She turns `TURN` seconds into it; the number is in `scripts/shed_stranger.gd` too.
`assets/audio/spirit.wav` (the tall figure, `scripts/forest_spirit.gd`) is composed the same way in `tools/compose_spirit.mjs`.
`assets/audio/story/` holds the sounds of the tense moments (dread, shock, unease, release), composed in `tools/compose_story_sounds.mjs`. `Music.tense(id)` plays one and quietens the scene's music; a line of a talk asks for it with `"tense": "unease"`, in a script or in `data/people.json`. Test: `tests/story_sounds_test.gd`.
