// Cuts the downloaded recordings (docs/SOUND_SOURCES.md) into what the game plays: loops for places, single calls, and steps.
// The input is raw mono 32-bit float at 44100 Hz, one <name>.f32 for each recording. The WAVs it writes are packed by tools/pack_sounds.gd.
// Run: node tools/cut_sounds.mjs <folder with .f32> <folder for .wav>
import fs from "fs";
const [IN, OUT] = process.argv.slice(2), RATE = 44100;

// from and long in seconds; level is the loudness the piece is brought to (dB, average).
const LOOPS = {
	forest: { from: 0.5, long: 50, level: -36 },
	wind: { from: 5, long: 30, level: -38 },
	night: { from: 9, long: 21, level: -38 },
	stream: { of: "stream2", from: 0.5, long: 15, level: -36 },
	waterfall: { from: 15, long: 30, level: -36 },
	fountain: { from: 8, long: 30, level: -37 },
	waves: { from: 1, long: 50, level: -34 },
	mill: { from: 3, long: 20, level: -37 },
	cafe: { from: 60, long: 45, level: -38 },
	fire: { from: 0.5, long: 22, level: -40 },
	clock: { from: 0.5, long: 16, level: -44, beat: true },
};
// Single sounds: [recording, second it begins] for each take, how long, and how loud the loudest moment gets. top and bottom are the
// highest and lowest tones kept (Hz), fade the seconds it takes to go at the end.
const ONES = {
	owl: { takes: [["owl", 0.1]], long: 1.1, peak: 0.16 },
	owl_long: { takes: [["owl", 5.1]], long: 1.6, peak: 0.16 },
	gull: { takes: [["gull", 0.05]], long: 3.6, peak: 0.12, fade: 0.8 },
	hens: { takes: [["hens", 8.6], ["hens", 1.8]], long: 1.9, peak: 0.14, fade: 0.4 },
	sheep: { takes: [["sheep", 0.5], ["sheep", 6.75]], long: 1.35, peak: 0.13, fade: 0.3 },
	cow: { takes: [["cow1", 0.85], ["cow2", 1.1]], long: 1.75, peak: 0.14, fade: 0.25 },
	woodpecker: { takes: [["woodpecker", 0.48]], long: 1.0, peak: 0.1, fade: 0.3 },
	frog: { takes: [["frog", 0.28]], long: 0.65, peak: 0.1 },
	duck: { takes: [["duck", 0.28]], long: 1.5, peak: 0.1 },
	foghorn: { takes: [["foghorn", 0.02]], long: 2.3, peak: 0.1, fade: 1.2, bottom: 30, top: 1200 },
	drip: { takes: [["drip", 0.1]], long: 1.3, peak: 0.14, fade: 0.5 },
	match: { takes: [["match", 0.12]], long: 1.1, peak: 0.26, fade: 0.3 },
	slash: { takes: [["slash", 0.44]], long: 1.6, peak: 0.34, fade: 0.4 },
	pick: { takes: [["pick", 0.38]], long: 1.6, peak: 0.38, fade: 0.4 },
	ladder: { takes: [["ladder", 0.42]], long: 1.85, peak: 0.3, fade: 0.3 },
	page: { takes: [["page", 0.9]], long: 0.95, peak: 0.24, fade: 0.2 },
	letterbox: { takes: [["letterbox", 1.25]], long: 0.8, peak: 0.32, fade: 0.25 },
	rooster: { takes: [["rooster", 0.33]], long: 1.95, peak: 0.1 },
	bell: { takes: [["bell", 55.0]], long: 8, peak: 0.12, fade: 4, top: 2500 },
	meow: { takes: [["meow2", 0.15]], long: 1.0, peak: 0.24 },
	purr: { takes: [["purr", 1]], long: 3, peak: 0.3, fade: 1, bottom: 120 },
	bark: { takes: [["talk", 6.87]], long: 0.42, peak: 0.3 },
	door: { takes: [["door", 5.9], ["door2", 0.05]], long: 1.35, peak: 0.24, fade: 0.3 },
	door_open: { takes: [["door2", 0.05]], long: 1.25, peak: 0.24, fade: 0.3 },
	door_close: { takes: [["door", 6.3]], long: 1.5, peak: 0.3, fade: 0.3 },
	lock: { takes: [["lock", 3.55]], long: 1.2, peak: 0.34 },
	shutter: { takes: [["shutter", 0.3]], long: 0.75, peak: 0.36 },
	hammer: { takes: [["wood", 1.24]], long: 2.4, peak: 0.34 },
	stone: { takes: [["rock", 36.4]], long: 3.1, peak: 0.4, fade: 0.8, top: 1800 },
	millstone: { takes: [["millstone", 30]], long: 4, peak: 0.26, fade: 1.8 },
	step_leaves: { takes: [3.43, 5.2, 9.78, 11.37, 16.52, 18.08, 20.9].map((t) => ["leaves", t]), long: 0.36, peak: 0.11 },
	step_grass: { takes: [2.64, 6.15, 14.1, 19.18, 21.74, 24.25].map((t) => ["leaves", t]), long: 0.3, peak: 0.06, top: 1300 },
	step_wood: { takes: [0.09, 0.7, 1.28, 1.87, 3.14, 3.55].map((t) => ["wood", t]), long: 0.2, peak: 0.1, top: 700 },
};

let seed = 11;
const random = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;
const make = (seconds, at) => Float32Array.from({ length: Math.round(seconds * RATE) }, (_, i) => at(i / RATE));
/** Made here, for want of a clean recording: a shoe on stone (the heel, then the sole with a little grit), and the bell over a shop door. */
function stoneStep() {
	const heel = 125 + 30 * random(), sole = 0.055 + 0.012 * random();
	let a = 0, b = 0;
	return make(0.24, (t) => {
		a += (random() - a) * 0.32; b += (a - b) * 0.07;
		const u = t - sole;
		return Math.sin(6.2832 * heel * t) * Math.exp(-t * 60) * Math.min(t / 0.001, 1) * 0.8 + (a - b) * (Math.exp(-t * 120) + (u > 0 ? 0.55 * Math.min(u / 0.006, 1) * Math.exp(-u * 45) : 0));
	});
}
function shopBell() {
	const strokes = [0, 0.09, 0.21, 0.36, 0.56].map((t, i) => [t, 0.9 ** i * (i % 2 ? 0.6 : 1) * 0.8 ** i]);
	return make(1.5, (t) => strokes.reduce((sum, [at, loud]) => { const u = t - at; return u < 0 ? sum : sum + loud * Math.min(u / 0.001, 1) * (Math.sin(6.2832 * 2093 * u) * Math.exp(-u * 5) + 0.5 * Math.sin(6.2832 * 3322 * u) * Math.exp(-u * 8) + 0.25 * Math.sin(6.2832 * 5480 * u) * Math.exp(-u * 16)); }, 0));
}
/** A box pushed over the ground (cardboard over grass and stone), and one set down. */
function boxPush() {
	let a = 0, b = 0;
	return make(0.42, (t) => { a += (random() - a) * 0.22; b += (a - b) * 0.03; return (a - b) * Math.sin(Math.PI * Math.min(1, t / 0.42)) ** 1.4 * (0.75 + 0.25 * Math.sin(6.2832 * 23 * t + 3 * b)); });
}
function boxDown() {
	let a = 0;
	return make(0.5, (t) => { a += (random() - a) * 0.14; return Math.sin(6.2832 * (88 - 40 * t) * t) * Math.exp(-t * 17) * Math.min(t / 0.002, 1) + a * 1.1 * Math.exp(-t * 32) + 0.25 * a * Math.exp(-Math.max(0, t - 0.09) * 40) * (t > 0.09 ? 1 : 0); });
}
/** A spoon against a bowl: a few thin rings, quickly gone. */
function cutlery(pitch) {
	return make(0.5, (t) => [1, 2.76, 5.4].reduce((s, f, i) => s + Math.sin(6.2832 * pitch * f * t) * Math.exp(-t * (16 + 9 * i)) / (i + 1), 0) * Math.min(t / 0.001, 1) + 0.35 * (random()) * Math.exp(-t * 160)
		+ (t > 0.17 ? 0.5 * Math.sin(6.2832 * pitch * 1.12 * (t - 0.17)) * Math.exp(-(t - 0.17) * 22) : 0));
}
const MADE = { cutlery: { takes: [1480, 1690, 1320].map(cutlery), peak: 0.06, fade: 0.1 }, box_push: { takes: [1, 2, 3].map(boxPush), peak: 0.08, fade: 0.1 }, box_down: { takes: [boxDown()], peak: 0.3 }, chime: { takes: [shopBell()], peak: 0.13 }, step_stone: { takes: [0, 1, 2, 3, 4, 5].map(stoneStep), peak: 0.09 } };

const read = (name) => { const f = `${IN}/${name}.f32`; if (!fs.existsSync(f)) return null; const b = fs.readFileSync(f); return new Float32Array(b.buffer.slice(b.byteOffset, b.byteOffset + (b.length & ~3))); };
function write(name, s) {
	const b = Buffer.alloc(44 + s.length * 2);
	b.write("RIFF", 0); b.writeUInt32LE(36 + s.length * 2, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
	b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(s.length * 2, 40);
	s.forEach((x, i) => b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, x)) * 32767), 44 + i * 2));
	fs.writeFileSync(`${OUT}/${name}.wav`, b);
}
/** Takes away what is under about 60 Hz (rumble, hum, a constant offset). */
function clean(x, hz = 60) { let low = 0; const a = 1 - Math.exp((-6.2832 * hz) / RATE); return x.map((v) => { low += (v - low) * a; return v - low; }); }
/** Takes away what is over a tone, so a sound is softer or further off. */
function soften(x, hz) { let p = 0, q = 0; const a = 1 - Math.exp((-6.2832 * hz) / RATE); return x.map((v) => { p += (v - p) * a; q += (p - q) * a; return q; }); }
const rms = (x) => Math.sqrt(x.reduce((s, v) => s + v * v, 0) / x.length);

fs.mkdirSync(OUT, { recursive: true });
for (const [name, o] of Object.entries(LOOPS)) {
	const raw = read(o.of ?? name);
	if (!raw) continue;
	// The end is blended into the beginning, so it goes round without a seam.
	const blend = Math.round((o.beat ? 0.02 : 1.5) * RATE), n = Math.round(o.long * RATE), at = Math.round(o.from * RATE);
	const x = clean(raw.slice(at, at + n + blend));
	if (x.length < n + blend) throw `${name}: the recording is too short`;
	const s = x.slice(0, n);
	for (let i = 0; i < blend; i++) { const t = i / blend; s[i] = x[i] * Math.sqrt(t) + x[n + i] * Math.sqrt(1 - t); }
	const gain = 10 ** (o.level / 20) / rms(s);
	// Single loud moments are held down, so nothing jumps out of the background.
	const top = 10 ** (o.level / 20) * 9;
	for (let i = 0; i < s.length; i++) s[i] = top * Math.tanh((s[i] * gain) / top);
	write("loop_" + name, s);
	console.log("loop", name, o.long + " s");
}
function finish(name, o, takes) {
	takes.forEach((s, k) => {
		const peak = s.reduce((m, v) => Math.max(m, Math.abs(v)), 0), fade = Math.min(s.length / 2, (o.fade ?? 0.12) * RATE);
		write(name + (takes.length > 1 ? "_" + (k + 1) : ""), s.map((v, i) => v * (o.peak / peak) * Math.min(1, i / 150) * Math.min(1, (s.length - i) / fade)));
	});
	console.log("one", name, "x" + takes.length);
}
for (const [name, o] of Object.entries(ONES)) {
	const takes = [];
	for (const [from, at] of o.takes) {
		const raw = read(from);
		if (!raw) throw `${name}: there is no ${from}.f32`;
		let s = raw.slice(Math.round(at * RATE), Math.round((at + o.long) * RATE));
		s = clean(s, o.bottom);
		takes.push(o.top ? soften(s, o.top) : s);
	}
	finish(name, o, takes);
}
for (const [name, o] of Object.entries(MADE)) finish(name, o, o.takes);
