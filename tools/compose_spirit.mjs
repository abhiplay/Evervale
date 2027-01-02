// Composes the breath of the tall figure (assets/audio/spirit.wav, scripts/forest_spirit.gd): wood that creaks far down, and air drawn in and
// let go. Quiet: it is heard under the music, not over it. Run: node tools/compose_spirit.mjs
import fs from "fs";
import { PLAY, note, echoes, wav } from "./compose_music.mjs";

const RATE = 32000;
const HEARD = 5;
const dry = [new Float32Array((HEARD + 4) * RATE), new Float32Array((HEARD + 4) * RATE)];
let seed = 71;
const random = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;
const hertz = (name) => 440 * 2 ** ((note(name) - 69) / 12);

// Air: noise through a narrow band that opens as it breathes in and closes as it breathes out.
for (const side of [0, 1]) {
	let low = 0, band = 0;
	for (let i = 0; i < 3.6 * RATE; i++) {
		const t = i / RATE;
		const breath = Math.sin((Math.PI * t) / 3.6) ** 2 * (0.8 + 0.2 * Math.sin(6.2832 * 0.7 * t + side));
		const f = 2 * Math.sin((Math.PI * (260 + 520 * breath)) / RATE);
		low += f * band;
		band += f * (random() - low - 0.12 * band);
		dry[side][i] += band * breath * 0.16;
	}
}
// A low note and the one beside it, which will not agree.
for (const [name, loud, side] of [["E2", 0.5, 0.4], ["F2", 0.34, 0.6], ["B2", 0.14, 0.5]]) {
	const sound = PLAY.strings(hertz(name), 3.4, 1);
	for (let i = 0; i < sound.length; i++) {
		const x = sound[i] * loud * Math.min(i / RATE / 1.2, 1);
		dry[0][i] += x * (1 - side);
		dry[1][i] += x * side;
	}
}
// Wood: short knocks that run together, as a bough does when it turns.
let phase = 0;
for (let i = 0; i < 1.3 * RATE; i++) {
	const t = i / RATE;
	phase += (26 + 30 * Math.sin((Math.PI * t) / 1.3)) / RATE;
	const x = Math.exp(-(phase % 1) * 16) * Math.sin(6.2832 * 210 * t) * Math.sin((Math.PI * t) / 1.3) * 0.22;
	dry[0][Math.round(0.5 * RATE) + i] += x;
	dry[1][Math.round(0.5 * RATE) + i] += x * 0.6;
}
const both = echoes(dry, 0.5).map((side) => side.slice(0, HEARD * RATE));
let peak = 0;
for (const side of both) for (const x of side) peak = Math.max(peak, Math.abs(x));
for (const side of both) for (let i = 0; i < side.length; i++) side[i] = (side[i] / peak) * 0.5 * Math.min((side.length - i) / RATE / 1.5, 1);
fs.writeFileSync("assets/audio/spirit.wav", wav(both));
const loud = (a, b) => { let s = 0; for (let i = a * RATE; i < b * RATE; i++) s += both[0][i | 0] ** 2; return Math.sqrt(s / ((b - a) * RATE)).toFixed(3); };
console.log("spirit.wav", both[0].length / RATE, "s; loudness each second:", [...Array(HEARD).keys()].map((s) => loud(s, s + 1)).join(" "));
