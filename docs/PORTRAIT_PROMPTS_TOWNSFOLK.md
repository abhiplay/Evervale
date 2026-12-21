# Townsman and Townswoman portrait prompts (for ChatGPT image generation)

Purpose: the two Town Square NPCs have in-world sprites but no dialogue portraits. These prompts
make a portrait set that matches the existing Elder Ashby and Rose portraits
(`assets/portraits/elder_ashby/`, `assets/portraits/rose/`).

How to use:
1. Paste **STYLE LOCK** + **SEED** for one character into the chat. Generate it. Pick the best one.
2. Keep that approved image in the chat. For every expression paste the matching **EXPRESSION**
   line, which edits the approved seed (the face, hair, clothes and lighting must not change).
3. Save each result as `neutral.png`, `smile.png`, ... in
   `C:\Users\IT\Downloads\Evervale\incoming\portraits\townsman\` and `...\townswoman\`.
4. Tell Claude. It cuts out the background, checks the edges, sizes the portraits to 384x497 like the
   others, names them, and wires them into `scripts/scene_dialogue.gd` PORTRAITS.

Do NOT upload the game sprites to ChatGPT (they are licensed for Evervale only). The descriptions
below are written from them.

## STYLE LOCK (paste first, every time)

```text
ROLE/PURPOSE: dialogue portrait for a 2D illustrated adventure game (Evervale), shown beside a text box.
VIEW: bust portrait, head to waist, slight three-quarter turn, facing slightly left, eyes toward the viewer.
ART DIRECTION: semi-realistic painterly game illustration, soft cel shading, thin clean dark outline,
warm natural colours, detailed face and fabric, gentle light from the upper left, no heavy shadows.
TECHNICAL OUTPUT: portrait aspect about 4:5 (for example 1024x1280), single character, PNG with a REAL
transparent background (no checkerboard, no white or grey backdrop, no ground shadow, no frame).
EXCLUDE: text, labels, captions, logos, signatures, mockup frames, scenery, extra people, cropped head,
watermarks, props floating off the body.
```

## TOWNSMAN (id `townsman_business`)

Seed (neutral):

```text
SUBJECT: a middle-aged village man in a smart but slightly worn business suit. Short dark brown hair
with a little grey at the temples, clean-shaven, kind tired eyes, an honest face. Blue-grey suit jacket,
cream shirt, dark tie, a soft grey felt hat held low in one hand in front of his chest (not on his head).
Neutral calm expression. He is a friendly local who runs errands around the town square.
```

Expressions (edit the approved seed; keep face, hair, suit, hat, lighting, line weight, canvas size):

| file | EXPRESSION line to paste |
|------|--------------------------|
| `neutral.png` | the approved seed |
| `smile.png` | A small polite smile, eyes warm. Everything else unchanged. |
| `happy.png` | A broad happy smile, eyebrows lifted. Everything else unchanged. |
| `laughing.png` | Laughing out loud, eyes crinkled, head tilted slightly back. Everything else unchanged. |
| `thinking.png` | Looking up and to the side, one eyebrow raised, free hand rubbing his chin. Everything else unchanged. |
| `surprised.png` | Eyebrows high, mouth a little open, eyes wide. Everything else unchanged. |
| `worried.png` | Brow knitted and slanted up in the middle, mouth tight. Everything else unchanged. |
| `sad.png` | Eyes downcast, mouth turned down, shoulders slightly lowered. Everything else unchanged. |
| `warm.png` | A gentle, fond smile looking straight at the viewer. Everything else unchanged. |
| `gesture.png` | Tipping his hat: the hat raised a little in his right hand, friendly nod. Everything else unchanged. |
| `wince.png` | Eyes squeezed half shut, a pained grimace, as if a thought slipped away. Everything else unchanged. |

## TOWNSWOMAN (id `townswoman_shorts`)

Seed (neutral):

```text
SUBJECT: a friendly young woman out for a walk in warm weather. Shoulder-length honey-brown hair with a
side-swept fringe, light freckles, bright hazel eyes. A soft lavender knit cardigan over a pale lilac
top, a small leaf-shaped pendant on a thin chain. Relaxed, open expression, neutral and approachable.
```

Expressions (same rule: edit the approved seed, keep everything else):

| file | EXPRESSION line to paste |
|------|--------------------------|
| `neutral.png` | the approved seed |
| `smile.png` | A small friendly smile. Everything else unchanged. |
| `happy.png` | A big bright smile, cheeks lifted. Everything else unchanged. |
| `laughing.png` | Laughing, eyes closed, one hand near her mouth. Everything else unchanged. |
| `thinking.png` | Looking up and aside, a finger on her chin, lips pursed. Everything else unchanged. |
| `surprised.png` | Eyes wide, mouth a small "oh", hand lifted to her chest. Everything else unchanged. |
| `worried.png` | Brows drawn together and up, biting her lower lip. Everything else unchanged. |
| `sad.png` | Eyes lowered and a little glassy, mouth turned down. Everything else unchanged. |
| `warm.png` | A soft, grateful smile looking right at the viewer. Everything else unchanged. |
| `gesture.png` | Giving a small wave with one hand, cheerful nod. Everything else unchanged. |
| `wince.png` | One eye shut, a sheepish wince with a rueful half smile. Everything else unchanged. |

## Checks to ask ChatGPT for, per image

- Is the background truly transparent? (If it paints a checkerboard or a white box, Claude will remove it
  and check the edges for halos, so just save the file as it is.)
- Same face, hair, outfit and lighting as the approved seed? If it drifted, regenerate from the seed,
  not from the last expression.
- No text or logo anywhere.
