// The words every portrait sheet is asked for with: node prompt.mjs <who> <1|2>
// Attach ref_<who>.png: the hooded woman for the drawing style, the earlier portrait for the face, the walking figure for the clothes.
export const WHO = {
  townswoman: 'the young woman with long wavy light brown hair, gold leaf necklace, small gold earrings, lilac cable-knit cardigan over a lilac top, the top of a cream skirt',
  townsman: 'the man of about fifty with dark hair greying at the temples, short grey beard and moustache, blue-grey three-piece suit, dark tie, white pocket square, watch chain, no hat on his head',
  henry: 'the man in his thirties with tousled light brown hair and short stubble, olive shirt with rolled sleeves, buttoned brown waistcoat, no apron',
  oliver: 'the man of 28 with wavy dark brown hair and light stubble, brown canvas jacket open over a grey-white shirt with a dark collar lining',
  amelia: 'the woman of 26 with long wavy auburn hair, half tied back, olive knitted cardigan over a cream button blouse, brown belt',
  evelyn: 'the woman of 29 with dark brown curly hair pinned up and loose strands, small gold pendant, beige knitted sleeves, dark green pinafore apron with small orange flowers',
  rose: 'the kind older woman with shoulder-length silver-grey hair, dusty red cardigan with a small golden flower brooch, cream blouse',
  elder_ashby: 'the dignified old man with short white hair and white beard, long ochre-brown coat with a dark brown collar and a small round gold pin, cream shirt, both hands resting on his cane where the pose allows',
  arthur: 'the weathered man of 58 with a grey beard, dark grey knitted beanie, old dark brown work jacket over a brown shirt',
  silas: 'the scholarly man of 48 with dark wavy hair, round thin glasses, brown tweed jacket, burgundy waistcoat, dark tie, small red pocket square',
};
const SETS = {
  1: 'Top row: 1 neutral, calm, mouth closed; 2 a gentle smile, mouth closed; 3 happy, a broad open smile; 4 laughing, eyes creased shut. Bottom row: 5 surprised, eyebrows up, mouth a little open; 6 thinking, one hand at the chin, eyes looking up to the side; 7 worried, brows drawn up in the middle; 8 sad, eyes lowered.',
  lead: 'Top row: 1 angry, brows down, mouth tight; 2 confused, one brow up, one hand scratching the head; 3 determined, steady look, one fist raised to the chest; 4 scared, eyes wide, one open hand up in front. Bottom row, four frames of talking, the same calm friendly face and the same pose with one open hand, only the mouth changes: 5 mouth closed; 6 mouth slightly open; 7 mouth open; 8 mouth wide open.',
  town: 'Exactly 1 row of 4. Left to right: 1 talking, calm friendly face, mouth slightly open; 2 explaining, one open hand held out to the side, mouth a little open; 3 warm, a soft fond smile with half-closed eyes and one hand on the heart; 4 wincing, one eye squeezed shut, teeth showing a little, shoulders pulled up.',
};
export function prompt(who, set) {
  const four = set === 'town';
  return `Create an image: a sheet of ${four ? 4 : 8} dialogue portraits of one and the same character for my illustrated adventure game. The attached board shows, left, my hooded woman: copy exactly HER DRAWING STYLE (thin clean dark outline, smooth flat colour, soft simple shading, natural adult proportions, clear lively colours), not her person. Next to her is the character to paint: ${WHO[who]}. Keep this face, hair, age and clothes, only drawn in the style of the hooded woman: no photographic skin, no painterly light, no big cartoon eyes. ${four ? '' : 'Exactly 2 rows of 4 equal cells. '}Every portrait: from the waist up, body turned slightly to the right, seen from the same distance, the head the same size and at the same height in every cell, exactly the same clothes, two arms, hands with five fingers. The whole figure stays inside its cell, with a gap around the head and arms; the body ends in a straight cut at the waist just above the bottom of the cell. ${SETS[set]} The mood is easy to read but natural. No text, no lines between the cells, no hats added. Background: one flat pure green (#00FF00), no shadows on it, no pure green in the clothes.`;
}
if (process.argv[2]) console.log(prompt(process.argv[2], process.argv[3] ?? '1'));
