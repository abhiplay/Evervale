// Makes the sound of Oliver sawing through the fallen trunk (assets/audio/saw.wav): strokes of rasping noise, to and fro, then the
// crack of the wood and the thud of the log. Run: node tools/compose_saw.mjs
import fs from "fs";
import { wav } from "./compose_music.mjs";

const RATE = 32000, HEARD = 5.2;
const out = new Float32Array(HEARD * RATE);
let seed = 7;
const random = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;
function rasp(at, seconds, hertz, loud) {
	let low = 0, band = 0;
	const f = 2 * Math.sin((Math.PI * hertz) / RATE);
	for (let i = 0; i < seconds * RATE; i++) {
		const t = i / RATE, along = t / seconds;
		low += f * band;
		band += f * (random() - low - 0.55 * band);
		const teeth = 0.55 + 0.45 * Math.sin(6.2832 * 74 * (t + 0.03 * Math.sin(along * Math.PI)));
		out[Math.round(at * RATE) + i] += band * teeth * Math.sin(Math.PI * along) ** 0.6 * loud;
	}
}
let at = 0.1;
for (let i = 0; i < 9; i++) {
	const pace = 0.4 - i * 0.012;
	rasp(at, pace * 0.86, i % 2 ? 1150 : 1600, i % 2 ? 0.5 : 0.7);
	at += pace;
}
// The crack, then the log comes down.
for (const [from, loud, fade] of [[at + 0.1, 0.9, 38], [at + 0.16, 0.6, 30], [at + 0.27, 0.8, 24]])
	for (let i = 0; i < 0.25 * RATE; i++) out[Math.round(from * RATE) + i] += random() * loud * Math.exp((-i / RATE) * fade);
let phase = 0, low = 0;
for (let i = 0; i < 0.8 * RATE; i++) {
	const t = i / RATE;
	phase += (6.2832 * (46 + 60 * Math.exp(-t * 16))) / RATE;
	low += (random() - low) * 0.08;
	out[Math.round((at + 0.62) * RATE) + i] += (Math.sin(phase) * Math.exp(-t * 6) + 1.6 * low * Math.exp(-t * 9)) * 0.95;
}
let peak = 0;
for (const x of out) peak = Math.max(peak, Math.abs(x));
const side = out.map((x) => (x / peak) * 0.75);
fs.writeFileSync("assets/audio/saw.wav", wav([side, side]));
console.log("saw.wav", HEARD, "s; sawing ends at", at.toFixed(2));
