// Composes the sound of the woman at the shed (assets/audio/suspense.wav), with the instruments of tools/compose_music.mjs: a low note that will not
// settle, a slow heart, a few drops of bell; at TURN she looks up and the strings break out, low drums run with her, and it dies away.
// Run: node tools/compose_suspense.mjs
import fs from "fs";
import { PLAY, note, echoes, wav } from "./compose_music.mjs";

const RATE = 32000;
const TURN = 6.0; // seconds: scripts/shed_stranger.gd turns her at this moment
const HEARD = 13;
const LENGTH = HEARD + 6;
const dry = [new Float32Array(LENGTH * RATE), new Float32Array(LENGTH * RATE)];
let seed = 23;
const random = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;

function put(sound, at, loud, side = 0, shape = () => 1) {
	const from = Math.round(at * RATE);
	const left = loud * Math.cos(((side + 1) * Math.PI) / 4), right = loud * Math.sin(((side + 1) * Math.PI) / 4);
	for (let i = 0; i < sound.length && from + i < dry[0].length; i++) {
		const x = sound[i] * shape(i / RATE);
		dry[0][from + i] += x * left;
		dry[1][from + i] += x * right;
	}
}
const hertz = (name) => 440 * 2 ** ((note(name) - 69) / 12);
const play = (who, name, at, seconds, loud, side, shape) => put(PLAY[who](hertz(name), seconds, 1), at, loud, side, shape);
function drum(from, to, seconds, skin = 1.4) {
	const out = new Float32Array(seconds * RATE);
	let phase = 0, low = 0;
	for (let i = 0; i < out.length; i++) {
		const t = i / RATE;
		phase += (6.2832 * (to + (from - to) * Math.exp(-t * 14))) / RATE;
		low += (random() - low) * 0.07;
		out[i] = Math.min(t / 0.003, 1) * Math.min((seconds - t) / 0.1, 1) * (Math.sin(phase) * Math.exp(-t * 3) + skin * low * Math.exp(-t * 26));
	}
	return out;
}

// The dark under it: E and F together, swelling, with a shiver high above.
const swell = (t) => 0.25 + 0.75 * (t / TURN) ** 1.6;
for (const [name, loud, side] of [["E2", 0.42, -0.2], ["F2", 0.3, 0.3], ["B2", 0.22, 0]]) play("strings", name, 0, TURN - 0.15, loud, side, swell);
for (const [name, side, pace] of [["E5", -0.6, 6.3], ["F5", 0.6, 7.1]])
	play("strings", name, 1.6, TURN - 1.75, 0.17, side, (t) => (t / (TURN - 1.7)) ** 1.5 * (0.6 + 0.4 * Math.sin(6.2832 * pace * t)));
for (const [name, at, side] of [["B5", 1.2, 0.4], ["A#5", 2.9, -0.4], ["F5", 4.3, 0.2]]) play("bell", name, at, 2, 0.12, side);
// A heart, quicker and quicker.
for (const [at, loud] of [[0.8, 0.35], [1.15, 0.22], [2.2, 0.4], [2.52, 0.26], [3.4, 0.46], [3.7, 0.3], [4.4, 0.54], [4.66, 0.36], [5.2, 0.62], [5.44, 0.42]]) put(drum(88, 46, 0.6, 0.5), at, loud);

// She looks up.
put(drum(140, 40, 2.6), TURN, 1);
for (const [name, side] of [["E2", 0], ["F3", -0.3], ["B3", 0.3], ["A#4", -0.5], ["E5", 0.5], ["F5", -0.2], ["B5", 0.2]])
	play("strings", name, TURN - 0.03, 1.5, 0.4, side, (t) => Math.exp(-t * 1.5) * (0.75 + 0.25 * Math.sin(6.2832 * 9 * t)));
play("piano", "E1", TURN, 3, 0.5, 0);
play("piano", "F1", TURN, 3, 0.4, 0);
// She runs: low drums and short strings, going away.
for (let i = 0; i < 17; i++) {
	const at = TURN + 1.15 + i * 0.17, far = 1 - i / 20;
	put(drum(i % 4 ? 96 : 120, i % 4 ? 58 : 46, 0.3), at, (i % 4 ? 0.34 : 0.6) * far, -0.4 * (i / 17));
	if (i % 2 === 0) play("strings", ["E3", "F3", "E3", "G3", "F3", "A#3", "B3", "F3", "E3"][i / 2], at, 0.2, 0.34 * far, 0.2 - 0.4 * (i / 17));
}
// What is left: the low note alone, and one bell.
for (const [name, side] of [["E2", -0.2], ["B2", 0.2]]) play("strings", name, TURN + 3.9, 2.6, 0.24, side, (t) => Math.exp(-t * 0.6));
play("bell", "A#5", TURN + 4.3, 2, 0.11, 0.3);

const both = echoes(dry, 0.4).map((side) => side.slice(0, HEARD * RATE));
let peak = 0;
for (const side of both) for (const x of side) peak = Math.max(peak, Math.abs(x));
for (const side of both) for (let i = 0; i < side.length; i++)
	side[i] = (Math.tanh((side[i] / peak) * 1.6) / Math.tanh(1.6)) * 0.8 * Math.min((side.length - i) / RATE / 2.5, 1) ** 1.4;
fs.writeFileSync("assets/audio/suspense.wav", wav(both));
const loud = (a, b) => { let s = 0; for (let i = a * RATE; i < b * RATE; i++) s += both[0][i | 0] ** 2; return Math.sqrt(s / ((b - a) * RATE)).toFixed(3); };
console.log("suspense.wav", both[0].length / RATE, "s; loudness each second:", [...Array(HEARD).keys()].map((s) => loud(s, s + 1)).join(" "));
