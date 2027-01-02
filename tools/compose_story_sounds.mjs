// Composes the sounds of the story's tense moments (assets/audio/story/*.wav), with the instruments of tools/compose_music.mjs:
//   dread   something is wrong and nobody can see what: a low note that will not settle, a slow heart, a shiver above it
//   shock   it is seen, or understood: one blow, and what rings after it
//   unease  a word that does not fit: two low piano notes and a bell half a step away
//   release the promise: the dark under everything lets go and the strings open
// Music.tense(id) plays them. Run: node tools/compose_story_sounds.mjs [folder]
import fs from "fs";
import { PLAY, note, echoes, wav } from "./compose_music.mjs";

const RATE = 32000;
const FOLDER = process.argv[2] ?? "assets/audio/story";
let seed = 47;
const random = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;
const hertz = (name) => 440 * 2 ** ((note(name) - 69) / 12);

function drum(from, to, seconds, skin = 0.5) {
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

// One sound: the notes are put on two sides, given their echo, and brought to a level.
function compose(name, heard, level, fade, write) {
	const dry = [0, 1].map(() => new Float32Array((heard + 5) * RATE));
	const put = (sound, at, loud, side = 0, shape = () => 1) => {
		const from = Math.round(at * RATE);
		const left = loud * Math.cos(((side + 1) * Math.PI) / 4), right = loud * Math.sin(((side + 1) * Math.PI) / 4);
		for (let i = 0; i < sound.length && from + i < dry[0].length; i++) {
			const x = sound[i] * shape(i / RATE);
			dry[0][from + i] += x * left;
			dry[1][from + i] += x * right;
		}
	};
	write((who, key, at, seconds, loud, side, shape) => put(PLAY[who](hertz(key), seconds, 1), at, loud, side, shape), put);
	const both = echoes(dry, 0.45).map((side) => side.slice(0, Math.round(heard * RATE)));
	let peak = 0;
	for (const side of both) for (const x of side) peak = Math.max(peak, Math.abs(x));
	for (const side of both) for (let i = 0; i < side.length; i++)
		side[i] = (Math.tanh((side[i] / peak) * 1.3) / Math.tanh(1.3)) * level * Math.min((side.length - i) / RATE / fade, 1) ** 1.3;
	fs.writeFileSync(`${FOLDER}/${name}.wav`, wav(both));
	const loud = (a, b) => { let s = 0, n = 0; for (let i = a * RATE; i < Math.min(b * RATE, both[0].length); i++, n++) s += both[0][i] ** 2; return Math.sqrt(s / n).toFixed(3); };
	console.log(name, heard, "s; loudness each second:", [...Array(Math.ceil(heard)).keys()].map((s) => loud(s, s + 1)).join(" "));
}

fs.mkdirSync(FOLDER, { recursive: true });

compose("dread", 13, 0.55, 4, (play, put) => {
	const swell = (t) => Math.min(t / 5, 1) ** 1.3 * (0.85 + 0.15 * Math.sin(6.2832 * 0.23 * t));
	for (const [key, loud, side] of [["D2", 0.42, -0.2], ["D#2", 0.26, 0.3], ["A2", 0.2, 0]]) play("strings", key, 0, 12, loud, side, swell);
	for (const [key, side, pace] of [["D5", -0.6, 5.7], ["D#5", 0.6, 6.6]])
		play("strings", key, 3, 9, 0.11, side, (t) => Math.max(Math.sin((Math.PI * t) / 9), 0) ** 1.5 * (0.6 + 0.4 * Math.sin(6.2832 * pace * t)));
	for (const [key, at, side] of [["A5", 2.1, 0.4], ["G#5", 5.2, -0.4], ["D#5", 8.4, 0.2]]) play("bell", key, at, 2, 0.1, side);
	for (let i = 0; i < 6; i++) {
		put(drum(84, 44, 0.6), 1.2 + i * 1.5, 0.34 + 0.03 * i);
		put(drum(84, 44, 0.6), 1.54 + i * 1.5, 0.2 + 0.02 * i);
	}
});

compose("shock", 6, 0.72, 3, (play, put) => {
	// A breath in, and the blow at 0.35 s.
	for (const key of ["D5", "D#5"]) play("strings", key, 0, 0.36, 0.2, 0, (t) => (t / 0.36) ** 2);
	put(drum(135, 38, 2.6, 1.2), 0.35, 1);
	for (const [key, side] of [["D2", 0], ["D#3", -0.3], ["A3", 0.3], ["G#4", -0.5], ["D5", 0.5], ["D#5", -0.2]])
		play("strings", key, 0.33, 2.2, 0.36, side, (t) => Math.exp(-t * 1.3) * (0.78 + 0.22 * Math.sin(6.2832 * 8 * t)));
	play("piano", "D1", 0.35, 4, 0.5, 0);
	play("piano", "D#1", 0.35, 4, 0.36, 0);
	play("strings", "D2", 1.6, 4, 0.22, -0.2, (t) => Math.min(t, 1) * Math.exp(-t * 0.5));
	play("bell", "G#5", 2.5, 2, 0.1, 0.35);
});

compose("unease", 5, 0.42, 2.5, (play) => {
	play("piano", "D2", 0.05, 4, 0.5, -0.2);
	play("piano", "G#2", 0.75, 3.6, 0.42, 0.2);
	play("bell", "A5", 1.5, 2, 0.13, 0.4);
	play("bell", "G#5", 1.95, 2, 0.11, -0.4);
	for (const [key, side] of [["D3", -0.4], ["D#3", 0.4]]) play("strings", key, 0.4, 3.6, 0.15, side, (t) => Math.sin((Math.PI * t) / 3.6) ** 2);
});

compose("release", 10, 0.6, 4, (play, put) => {
	// The dark note sinks away...
	for (const [key, loud, side] of [["D2", 0.45, -0.2], ["D#2", 0.34, 0.3], ["G#3", 0.16, 0]]) play("strings", key, 0, 4, loud, side, (t) => Math.min(t / 0.6, 1) * Math.exp(-t * 0.9));
	put(drum(70, 34, 2.4, 0.3), 0.3, 0.6);
	// ...and a clear chord opens over it, from below upwards.
	for (const [key, at, loud, side] of [["D3", 2.4, 0.3, -0.3], ["A3", 2.8, 0.26, 0.3], ["D4", 3.2, 0.24, -0.1], ["F#4", 3.7, 0.24, 0.2], ["A4", 4.2, 0.18, -0.4], ["E5", 4.8, 0.12, 0.4]])
		play("strings", key, at, 9.5 - at, loud, side, (t) => Math.min(t / 1.4, 1));
	for (const [key, at, side] of [["A5", 4.0, 0.3], ["D6", 4.6, -0.3], ["F#5", 5.4, 0.1]]) play("bell", key, at, 2.5, 0.13, side);
});
