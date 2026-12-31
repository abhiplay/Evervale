# Opening film: the shots as AI video

Decided by the owner on 31 December 2026: the speaking faces are made with an image-to-video tool with lip sync. The mouth moved inside the painting
(`speaking_test.mp4`) was turned down: mouth, eyes and the stiffness of the whole face.

Start with **S3** alone. Only if it pleases, make the rest.

**Settings for every clip:** the picture as the first frame, 16:9, 1080p or the best there is, no music, no subtitles, no watermark.
**Put this into the box for what to avoid, if there is one:** subtitles, text, exaggerated mouth, wide open mouth, big gestures, face changing, extra fingers, camera shake, zoom out.

| Shot | Picture | Voice | Save in Downloads as |
|---|---|---|---|
| S2 | `ask.png` | `s02_oliver` | `ask.mp4` |
| S3 | `hopeful.png` | `s03_amelia` | `hopeful.mp4` |
| S4 | `relief.png` | `s04_oliver` | `relief.mp4` |
| S8 | `sure.png` | `s08_oliver` | `sure.mp4` |
| S11 | `parked.png` (after it is repainted) | `s11_amelia` | `parked.mp4` |
| S10 | `pets.png` | none | `pets.mp4` |

## Prompts

**S3, hopeful:** Painted illustration style, keep the painting's look exactly. A young woman in the passenger seat of a moving car looks at the driver and speaks quietly and warmly, thinking between the phrases. Small natural mouth movements, soft smile that grows at the end, natural blinking, a slight tilt of the head, gentle breathing. Loose hair moves a little. Golden trees pass by outside the window and their light runs softly over her face. The man in the foreground stays still and out of focus. Very slow push in.

**S2, ask:** Painted illustration style, keep the painting's look exactly. The man at the wheel speaks quietly, a little unsure, glancing from the road toward the woman and back. Only the man speaks. The woman leans on her hand, listens, blinks and smiles faintly, her mouth stays closed. His hand rests on the steering wheel with tiny corrections. Trees pass by outside, their light runs over both faces. Very slow push in.

**S4, relief:** Painted illustration style, keep the painting's look exactly. The man drives, looks up the road and speaks softly with relief; a small smile comes at the end and he breathes out. Small natural mouth movements, natural blinking, a slight nod. Trees pass by outside. Very slow push in.

**S8, sure:** Painted illustration style, keep the painting's look exactly. The man speaks, sure and happy, and turns his eyes toward the woman. Only the man speaks. The woman keeps her mouth closed, smiles more and looks at him. Natural blinking, hair moving a little, bright trees passing by. Very slow push in.

**S11, parked:** Painted illustration style, keep the painting's look exactly. The car stands still. The woman, eyes closed, says two soft words with a contented sigh, then slowly opens her eyes. Only the woman speaks. The man smiles with his mouth closed and looks at the house ahead. Leaves move gently outside. Still camera.

**S10, pets:** Painted illustration style, keep the painting's look exactly. The black Labrador pants happily, his tongue and ears move, he looks from side to side. The orange cat blinks, turns its head and an ear twitches. The car moves gently, golden trees pass by behind them. Still camera.

## Into the game

Godot plays Ogg Theora only: `ffmpeg -i <shot>.mp4 -c:v libtheora -q:v 9 -g 30 -c:a libvorbis -q:a 5 <shot>.ogv`. Tried on the owner's computer in full HD: it runs smoothly.
