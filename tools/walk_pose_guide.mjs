// Draws the walk pose guide sent with every walk-sheet request: a mannequin, right limbs blue and left limbs red, 8 frames per direction.
// node tools/walk_pose_guide.mjs <out.svg> <figure height> <south,east,north,...> [stand]   (stand: a ninth, standing figure first in each row; only: one row of standing figures)
// A last word "cane" gives a walking stick in the right hand, set down with the left foot, and an old man's small steps.
import fs from 'node:fs';
const [out, height, list, stand] = process.argv.slice(2);
const DIRS = { south: [0, 1], east: [1, 0], north: [0, -1], south_east: [0.72, 0.7], north_east: [0.72, -0.7] };
const cane = process.argv.includes('cane'), CALM = cane ? 0.68 : 1;
const dirs = list.split(','), W = 1536, H = 1024, U = +height, TILT = 30 * Math.PI / 180, PITCH = Math.sin(TILT), RISE = Math.cos(TILT), rad = Math.PI / 180;
let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}"><rect width="100%" height="100%" fill="#00ff00"/>`;
// A point is [side (left is +), forward, up], in body heights.
const swing = (at, angle, length) => [at[0], at[1] + Math.sin(angle) * length, at[2] - Math.cos(angle) * length];
function pose(frame) {
  const still = frame < 0;
  const phase = frame / 8 * 2 * Math.PI, parts = [], feet = [];
  let grip;
  for (const [side, shift, colour] of [[1, Math.PI, '#e03030'], [-1, 0, '#2850e0']]) {
    const p = (phase + shift) % (2 * Math.PI), lifted = !still && p > Math.PI ? Math.sin(p - Math.PI) : 0;
    const hip = [side * 0.05, 0, 0.45], thigh = (still ? 2 : (24 * Math.cos(p) + lifted * 14) * CALM) * rad, knee = swing(hip, thigh, 0.215);
    const ankle = swing(knee, thigh - (still ? 2 : 5 + 58 * lifted * CALM) * rad, 0.205);
    const tilt = still ? 0 : (p < 0.3 ? 16 : Math.abs(p - Math.PI) < 0.3 ? -32 : -30 * lifted) * rad;
    const toe = [ankle[0] + side * 0.012, ankle[1] + Math.cos(tilt) * 0.075, ankle[2] - 0.012 + Math.sin(tilt) * 0.075];
    feet.push(ankle[2], toe[2]);
    parts.push([hip, knee, 0.078, colour], [knee, ankle, 0.06, colour], [ankle, toe, 0.05, '#202020']);
    const shoulder = [side * 0.115, 0, 0.75], arm = still ? 0 : -22 * Math.cos(p) * CALM * rad, elbow = swing(shoulder, arm, 0.145), hand = swing(elbow, arm + 16 * rad, 0.14);
    parts.push([shoulder, elbow, 0.05, colour], [elbow, hand, 0.042, colour]);
    if (cane && side < 0) grip = hand;
  }
  parts.push([[0, 0, 0.5], [0, 0, 0.72], 0.17, '#d8d8d8'], [[0, 0.01, 0.895], [0, 0.01, 0.925], 0.125, '#f0c8a0'], [[0, 0.08, 0.89], [0, 0.1, 0.89], 0.03, '#803010']);
  if (cane) {
    // The stick keeps time with the left leg: on the ground while that foot is, lifted a little while it swings.
    const p = (phase + Math.PI) % (2 * Math.PI), up = !still && p > Math.PI ? Math.sin(p - Math.PI) * 0.05 : 0;
    parts.push([grip, [grip[0] - 0.02, still ? 0.09 : 0.06 + 0.11 * Math.cos(p), Math.min(...feet) + up], 0.022, '#f0a020']);
  }
  return [parts, Math.min(...feet) - 0.03];
}
// The camera looks down from in front (TILT), a little nearer to the head than to the feet, as in Elder Ashby's picture.
function draw(name, frame, cx, ground) {
  const f = DIRS[name], left = [f[1], -f[0]], [parts, low] = pose(frame);
  const size = (z) => 0.86 + 0.24 * z;
  const flat = (p) => { const x = p[0] * left[0] + p[1] * f[0], near = p[0] * left[1] + p[1] * f[1]; return [cx + x * U * size(p[2]), ground - (p[2] - low) * RISE * U + near * PITCH * U, near * RISE + p[2] * PITCH, size(p[2])]; };
  for (const [a, b, thick, colour] of parts.map((q) => [flat(q[0]), flat(q[1]), q[2], q[3]]).sort((m, n) => m[0][2] + m[1][2] - n[0][2] - n[1][2])) {
    const w = thick * U * (a[3] + b[3]) / 2;
    for (const [width, c] of [[w + 4, '#101010'], [w, colour]])
      svg += `<line x1="${a[0].toFixed(1)}" y1="${a[1].toFixed(1)}" x2="${(b[0] + 0.01).toFixed(1)}" y2="${b[1].toFixed(1)}" stroke="${c}" stroke-width="${width.toFixed(1)}" stroke-linecap="round"/>`;
  }
}
// Rows such as south:s4567 name the frames themselves: s is standing, 1 to 8 are the steps.
if (list.includes(':')) dirs.forEach((line, row) => [...line.split(':')[1]].forEach((c, i, all) => draw(line.split(':')[0], c === 's' ? -1 : c - 1, W / all.length * (i + 0.5), H / dirs.length * (row + 1) - U * 0.09 - 8)));
// split: one direction in two rows of four, for bigger figures.
else if (stand === 'split') for (let i = 0; i < 8; i++) draw(dirs[0], i, W / 4 * (i % 4 + 0.5), H / 2 * (1 + (i >> 2)) - U * 0.09 - 8);
else if (stand === 'only') dirs.forEach((name, i) => draw(name, -1, W / dirs.length * (i + 0.5), H - 120));
else dirs.forEach((name, row) => {
  const from = stand ? -1 : 0, wide = W / (8 - from);
  for (let i = from; i < 8; i++) draw(name, i, wide * (i - from + 0.5), H / dirs.length * (row + 1) - U * 0.09 - 8);
});
fs.writeFileSync(out, svg + '</svg>');
