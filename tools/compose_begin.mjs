// Composes the sound of a new game (assets/audio/begin.wav), with the instruments of tools/compose_music.mjs: a deep drum and low strings, a swell that
// climbs while the title goes black, and at REVEAL a great open chord as the first scene appears. It ends in G, where the town's music begins.
// Run: node tools/compose_begin.mjs
import fs from "fs";
import { PLAY, note, echoes, wav } from "./compose_music.mjs";

const RATE = 32000;
const REVEAL = 3.2; // seconds: scripts/start_screen.gd shows the scene at this moment (BEGIN_REVEAL)
const HEARD = 9.5;
const LENGTH = HEARD + 6.5; // quiet at the end: the echoes go round, and must find nothing there
const dry = [new Float32Array(LENGTH * RATE), new Float32Array(LENGTH * RATE)];

let seed = 11;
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

/** A great drum: a tone that falls as it dies, and the skin itself. */
function drum(from, to, seconds) {
	const out = new Float32Array(seconds * RATE);
	let phase = 0, low = 0;
	for (let i = 0; i < out.length; i++) {
		const t = i / RATE;
		phase += (6.2832 * (to + (from - to) * Math.exp(-t * 14))) / RATE;
		low += (random() - low) * 0.07;
		out[i] = Math.min(t / 0.003, 1) * Math.min((seconds - t) / 0.2, 1) * (Math.sin(phase) * Math.exp(-t * 2.4) + 0.4 * Math.sin(2.1 * phase) * Math.exp(-t * 7) + 1.6 * low * Math.exp(-t * 26));
	}
	return out;
}
/** Air that rises to a point and stops there: a cymbal heard backwards. */
function rush(seconds) {
	const out = new Float32Array(seconds * RATE);
	let a = 0, b = 0;
	for (let i = 0; i < out.length; i++) {
		const part = i / out.length;
		const x = random();
		a += (x - a) * (0.12 + 0.5 * part);
		b += (a - b) * 0.06;
		out[i] = (a - b) * part ** 3.2 * Math.min((1 - part) / 0.015, 1);
	}
	return out;
}

// The dark: E minor, then C, then D pulling up to what comes.
put(drum(120, 41, 2.6), 0, 0.85);
for (const [name, at, side] of [["E2", 0, 0], ["B2", 0, -0.3], ["E3", 0, 0.3], ["C2", 1.3, 0], ["G2", 1.3, -0.3], ["E3", 1.3, 0.3], ["D2", 2.2, 0], ["A2", 2.2, -0.3], ["F#3", 2.2, 0.3]])
	play("strings", name, at, at === 0 ? 1.2 : 0.95, 0.42, side, (t) => 0.7 + 0.3 * Math.min((at + t) / REVEAL, 1));
for (const [name, side] of [["B3", -0.5], ["E4", 0.5], ["G4", -0.2]]) play("voices", name, 0.5, 1.6, 0.2, side);
for (const [name, side] of [["C4", -0.5], ["F#4", 0.5], ["A4", 0.2], ["D5", -0.2]]) play("voices", name, 1.9, 1.25, 0.26, side);
// A heart that quickens under it.
for (const [at, loud] of [[1.1, 0.3], [1.75, 0.36], [2.2, 0.42], [2.55, 0.48], [2.8, 0.54], [3.0, 0.6]]) put(drum(105, 52, 0.7), at, loud);
put(rush(2.3), REVEAL - 2.3, 0.55);
// The harp runs up to the light.
["D4", "E4", "F#4", "A4", "B4", "D5", "E5", "F#5", "A5", "B5"].forEach((name, i) => play("harp", name, REVEAL - 0.8 + i * 0.08, 0.5, 0.14 + i * 0.012, -0.6 + i * 0.12));

// The light: G, wide open, with two notes of hope over it.
put(drum(135, 49, 3), REVEAL, 1);
for (const [name, side] of [["G1", 0], ["G2", 0], ["D3", -0.4], ["B3", 0.4], ["G3", 0.2]]) play("strings", name, REVEAL - 0.35, 3.6, 0.42, side);
for (const [name, side] of [["D4", -0.6], ["G4", 0.6], ["B4", -0.2], ["D5", 0.3]]) play("voices", name, REVEAL - 0.2, 3.2, 0.24, side);
for (const [name, side] of [["G2", 0], ["D3", -0.2], ["B3", 0.1], ["G4", 0.2]]) play("piano", name, REVEAL, 3.6, 0.34, side);
for (const [name, at] of [["D5", 0], ["G5", 0.02], ["B5", 0.9], ["A5", 1.8], ["D6", 2.4]]) play("bell", name, REVEAL + at, 2, 0.13, 0.25);

const both = echoes(dry, 0.42).map((side) => side.slice(0, HEARD * RATE));
let peak = 0;
for (const side of both) for (const x of side) peak = Math.max(peak, Math.abs(x));
for (const side of both) for (let i = 0; i < side.length; i++) {
	const x = Math.tanh((side[i] / peak) * 1.5) / Math.tanh(1.5); // fuller, with its peaks rounded
	side[i] = x * 0.8 * Math.min((side.length - i) / RATE / 3.5, 1) ** 1.4;
}
fs.writeFileSync("assets/audio/begin.wav", wav(both));
const loud = (a, b) => { let s = 0; for (let i = a * RATE; i < b * RATE; i++) s += both[0][i | 0] ** 2; return Math.sqrt(s / ((b - a) * RATE)).toFixed(3); };
console.log("begin.wav", both[0].length / RATE, "s; loudness each second:", [0, 1, 2, 3, 4, 5, 6, 7, 8].map((s) => loud(s, s + 1)).join(" "));
