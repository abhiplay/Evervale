// Draws the pose guide sent with a walk-sheet request for a four-legged animal: 8 steps in two rows of four.
// node tools/dog_pose_guide.mjs <out.svg> <south|east|north> <size>
// Right front leg blue, right hind leg light blue, left front leg red, left hind leg orange. The feet land in the order of a real walk:
// left hind, left front, right hind, right front. Three feet, or two, are always on the ground.
import fs from 'node:fs';
const [out, view, size] = process.argv.slice(2);
const W = 1536, H = 1024, U = +size, TILT = 30 * Math.PI / 180, PITCH = Math.sin(TILT), RISE = Math.cos(TILT);
const f = { south: [0, 1], east: [1, 0], north: [0, -1] }[view], left = [f[1], -f[0]];
const LEGS = [ // name, side (left is +), along the body, time of landing, colour, knee bends towards
  [1, -0.42, 0, '#f08a20', 1], [1, 0.40, 0.25, '#e03030', -1], [-1, -0.42, 0.5, '#50c0f0', 1], [-1, 0.40, 0.75, '#2850e0', -1]];
const STANCE = 0.62, STRIDE = 0.16, HIP = 0.6, BONE = 0.296;
let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}"><rect width="100%" height="100%" fill="#00ff00"/>`;
function foot(p) {
  if (p < STANCE) return [STRIDE * (1 - 2 * p / STANCE), 0];
  const s = (p - STANCE) / (1 - STANCE);
  return [STRIDE * (2 * s - 1), 0.13 * Math.sin(s * Math.PI)];
}
function pose(frame) {
  const parts = [];
  for (const [side, along, land, colour, bend] of LEGS) {
    const [y, z] = foot((frame / 8 - land + 1) % 1), x = side * 0.13, hip = [x, along, HIP], sole = [x, along + y, z + 0.03];
    const dy = sole[1] - hip[1], dz = sole[2] - hip[2], d = Math.min(Math.hypot(dy, dz), BONE * 2 - 0.001), out = Math.sqrt(BONE * BONE - d * d / 4);
    const knee = [x, hip[1] + dy / 2 - dz / d * out * bend, hip[2] + dz / 2 + dy / d * out * bend];
    parts.push([hip, knee, 0.13, colour], [knee, sole, 0.085, colour], [sole, [x, sole[1] + 0.07, sole[2] - 0.005], 0.075, '#202020']);
  }
  const wag = Math.sin(frame / 8 * 2 * Math.PI) * 0.08, nod = Math.cos(frame / 8 * 4 * Math.PI) * 0.015;
  parts.push([[0, -0.36, 0.68], [0, 0.32, 0.68], 0.36, '#d8d8d8'], [[0, 0.42, 0.76], [0, 0.56, 0.95 + nod], 0.2, '#d8d8d8'],
    [[0, 0.6, 1.0 + nod], [0, 0.66, 1.0 + nod], 0.26, '#f0c8a0'], [[0, 0.78, 0.94 + nod], [0, 0.88, 0.92 + nod], 0.13, '#803010'],
    [[0, -0.52, 0.74], [wag, -0.82, 0.6], 0.07, '#d8d8d8']);
  return parts;
}
for (let i = 0; i < 8; i++) {
  const cx = W / 4 * (i % 4 + 0.5), ground = H / 2 * (1 + (i >> 2)) - ({ east: 120, south: 150, north: 110 })[view];
  const flat = (p) => { const x = p[0] * left[0] + p[1] * f[0], near = p[0] * left[1] + p[1] * f[1]; return [cx + x * U, ground - p[2] * RISE * U + near * PITCH * U, near * RISE + p[2] * PITCH]; };
  for (const [a, b, thick, colour] of pose(i).map((q) => [flat(q[0]), flat(q[1]), q[2], q[3]]).sort((m, n) => m[0][2] + m[1][2] - n[0][2] - n[1][2]))
    for (const [w, c] of [[thick * U + 4, '#101010'], [thick * U, colour]])
      svg += `<line x1="${a[0].toFixed(1)}" y1="${a[1].toFixed(1)}" x2="${(b[0] + 0.01).toFixed(1)}" y2="${b[1].toFixed(1)}" stroke="${c}" stroke-width="${w.toFixed(1)}" stroke-linecap="round"/>`;
}
fs.writeFileSync(out, svg + '</svg>');
