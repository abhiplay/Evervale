// Listens to a recorded line and writes how the mouth goes with it, for scripts/cutscenes/opening_story.gd.
// node tools/make_lip_track.mjs <voice.wav or .mp3> <out.json>      (needs ffmpeg)
// open: how far the lips are apart; round: how round they are, as for "oh" and "oo". Both 0 to 1, RATE times a second.
import { execFileSync } from "node:child_process";
import { writeFileSync } from "node:fs";
import { basename } from "node:path";

const RATE = 30, HZ = 16000, WINDOW = 640; // 40 ms
const [from, to] = process.argv.slice(2);
const raw = execFileSync("ffmpeg", ["-v", "error", "-i", from, "-ac", "1", "-ar", String(HZ), "-f", "s16le", "-"], { maxBuffer: 1 << 28 });
const sound = new Int16Array(raw.buffer, raw.byteOffset, raw.length >> 1);
const seconds = sound.length / HZ;

// The strength of a band of tones around one moment.
function band(middle, low, high) {
	let sum = 0, tones = 0;
	for (let hz = low; hz <= high; hz += 50, tones++) {
		let re = 0, im = 0;
		for (let i = 0; i < WINDOW; i++) {
			const v = (sound[middle - WINDOW / 2 + i] ?? 0) / 32768 * (0.5 - 0.5 * Math.cos(2 * Math.PI * i / WINDOW));
			re += v * Math.cos(2 * Math.PI * hz * i / HZ);
			im -= v * Math.sin(2 * Math.PI * hz * i / HZ);
		}
		sum += re * re + im * im;
	}
	return Math.sqrt(sum / tones);
}

const steps = Math.ceil(seconds * RATE) + 1;
const loud = [], bright = [], dark = [];
for (let i = 0; i < steps; i++) {
	const middle = Math.round(i / RATE * HZ);
	loud.push(band(middle, 250, 1000)); // an open mouth lets these through; hissing sounds do not have them
	dark.push(band(middle, 300, 900));
	bright.push(band(middle, 1300, 2600));
}
const top = [...loud].sort((a, b) => a - b)[Math.floor(steps * 0.95)] || 1;
const clamp = (v) => Math.min(1, Math.max(0, v));
const smooth = (list) => list.map((v, i) => ((list[i - 1] ?? 0) + 2 * v + (list[i + 1] ?? 0)) / 4);
const open = smooth(loud.map((v) => Math.pow(clamp((v / top - 0.06) / 0.94), 0.7)));
const round = smooth(smooth(loud.map((v, i) => v > top * 0.12 ? clamp((dark[i] / (bright[i] + 1e-6) - 5) / 9) : 0)));
const short = (list) => list.map((v) => Math.round(v * 1000) / 1000);
writeFileSync(to, JSON.stringify({ file: basename(from), seconds: Math.round(seconds * 1000) / 1000, rate: RATE, open: short(open), round: short(round) }));
console.log(basename(from), seconds.toFixed(2) + " s", "open " + Math.max(...open).toFixed(2), "round " + Math.max(...round).toFixed(2));
