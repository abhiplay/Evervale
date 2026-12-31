// Makes the menu sounds (assets/audio/ui/*.wav): taps of wood, a page being turned, two small bells; and water poured from a can
// (assets/audio/garden/pour.wav); a dog digging in sand (assets/audio/pets/dig.wav); and fishing (assets/audio/fishing/*.wav). All made from waves and noise here.
// Run: node tools/make_sounds.mjs
import fs from "fs";

const RATE = 44100;
const OUT = "assets/audio/ui/";
let seed = 7;
const random = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;

function make(seconds, at) {
	const out = new Float32Array(Math.round(seconds * RATE));
	for (let i = 0; i < out.length; i++) out[i] = at(i / RATE);
	return out;
}
const sum = (...all) => make(Math.max(...all.map((a) => a.length)) / RATE, () => 0).map((_, i) => all.reduce((a, b) => a + (b[i] ?? 0), 0));
const later = (sound, seconds) => Float32Array.from([...new Float32Array(Math.round(seconds * RATE)), ...sound]);

/** A fingertip on wood: a few short hollow tones and the touch itself. */
function tap(pitch, loud, seconds = 0.12) {
	let low = 0;
	return make(seconds, (t) => {
		low += (random() - low) * 0.3;
		const body = Math.sin(6.2832 * pitch * t) * Math.exp(-t * 55) + 0.5 * Math.sin(6.2832 * pitch * 2.42 * t) * Math.exp(-t * 95) + 0.2 * Math.sin(6.2832 * pitch * 4.1 * t) * Math.exp(-t * 160);
		return loud * Math.min(t / 0.0015, 1) * (body + low * 0.8 * Math.exp(-t * 300));
	});
}

/** Paper moving through the air: noise whose brightness goes from one tone to another, with the crackle of the sheet. */
function page(seconds, from, to, loud) {
	let a = 0, b = 0, c = 0, crackle = 0;
	return make(seconds, (t) => {
		const part = t / seconds;
		const f = from + (to - from) * part;
		const w = 1 - Math.exp((-6.2832 * f) / RATE);
		const x = random();
		a += (x - a) * w;
		b += (a - b) * w;
		c += (b - c) * 0.045; // what is under about 300 Hz is taken away
		if (random() > 0.9972) crackle = 0.5 + 0.5 * Math.abs(random());
		crackle *= 0.985;
		const swell = Math.sin(Math.PI * Math.pow(part, 0.6)) ** 1.5;
		return loud * swell * (b - c) * (0.75 + 1.3 * crackle);
	});
}

function bell(pitch, loud) {
	return make(1.1, (t) => loud * Math.min(t / 0.004, 1) * Math.min((1.1 - t) / 0.2, 1) * (Math.sin(6.2832 * pitch * t) * Math.exp(-t * 4.5) + 0.3 * Math.sin(6.2832 * pitch * 2.76 * t) * Math.exp(-t * 9)));
}

/** Water from a watering can onto soil: a soft shower, the patter of drops on the ground, and the glug of the can. */
function pour(seconds) {
	const out = new Float32Array(Math.round(seconds * RATE));
	const flow = (t) => Math.min(t / 0.25, 1) * Math.min((seconds - t) / 0.7, 1);
	let low = 0, high = 0, air = 0, wander = 1;
	for (let i = 0; i < out.length; i++) {
		const t = i / RATE, x = random();
		low += (x - low) * 0.42;
		high += (low - high) * 0.09;
		air += (random() - air) * 0.0006;
		wander = 1 + air * 9;
		out[i] = (low - high) * 0.13 * flow(t) * wander;
	}
	const ring = (at, pitch, rise, decay, loud) => {
		const from = Math.round(at * RATE), n = Math.round((5 / decay) * RATE);
		let phase = 0;
		for (let i = 0; i < n && from + i < out.length; i++) {
			const t = i / RATE;
			phase += (6.2832 * pitch * (1 + rise * t)) / RATE;
			out[from + i] += loud * Math.min(t / 0.0008, 1) * Math.sin(phase) * Math.exp(-t * decay);
		}
	};
	const any = () => Math.abs(random());
	// Drops: each is a tiny bubble whose tone rises as it closes.
	for (let t = 0.05; t < seconds - 0.05; t += 0.002 + 0.007 * any()) ring(t, 900 + 2600 * any() ** 1.5, 4 + 8 * any(), 130 + 170 * any(), 0.075 * any() * flow(t));
	// The can: low, round bubbles, not quite regular.
	for (let t = 0.08; t < seconds - 0.6; t += 0.13 + 0.09 * any()) ring(t, 260 + 190 * any(), 3 + 4 * any(), 32 + 14 * any(), 0.12 * (0.6 + 0.4 * any()) * flow(t));
	return out;
}

/** A dog's paws in dry sand: quick scrapes, two paws in turn, and the grains falling behind him. */
function dig(seconds) {
	const out = new Float32Array(Math.round(seconds * RATE));
	for (let at = 0.02, paw = 0; at < seconds - 0.2; at += 0.11 + 0.02 * Math.abs(random()), paw ^= 1) {
		let low = 0, high = 0;
		const from = Math.round(at * RATE), long = 0.085, loud = 0.42 + 0.2 * Math.abs(random());
		for (let i = 0; i < long * RATE && from + i < out.length; i++) {
			const t = i / RATE / long;
			low += (random() - low) * (paw ? 0.34 : 0.27);
			high += (low - high) * 0.06;
			out[from + i] += (low - high) * loud * Math.sin(Math.PI * t ** 0.6) * (1 - t);
		}
	}
	for (let i = 0; i < out.length; i++) if (Math.abs(random()) > 0.996) out[i] += random() * 0.05;
	return out;
}

/** A rod swung through the air, and the line running out behind it. */
function cast() {
	let a = 0, b = 0, c = 0;
	return make(0.62, (t) => {
		const f = 500 + 2600 * Math.exp(-(((t - 0.16) / 0.09) ** 2));
		const w = 1 - Math.exp((-6.2832 * f) / RATE);
		a += (random() - a) * w; b += (a - b) * w; c += (b - c) * 0.05;
		const line = t > 0.2 ? 0.05 * Math.max(0, Math.sin(6.2832 * 46 * t)) ** 6 * Math.exp(-(t - 0.2) * 5) * random() : 0;
		return 0.95 * Math.exp(-(((t - 0.17) / 0.1) ** 2)) * (b - c) + line;
	});
}

/** Something falling into water: the slap, the bubble that closes over it, and drops. */
function splash(seconds, size, loud) {
	let low = 0, high = 0, phase = 0;
	const drops = Array.from({ length: Math.round(5 + size * 26) }, () => [0.06 + Math.abs(random()) * seconds * 0.6, 700 + 1900 * Math.abs(random()), 0.05 * Math.abs(random())]);
	return make(seconds, (t) => {
		low += (random() - low) * (0.5 - 0.25 * size); high += (low - high) * 0.08;
		phase += (6.2832 * (430 - 250 * size) * (1 + 7 * t)) / RATE;
		let out = (low - high) * size * Math.min(t / 0.004, 1) * Math.exp(-t * (15 - 9 * size)) + 0.5 * Math.sin(phase) * Math.min(t / 0.003, 1) * Math.exp(-t * (26 - 8 * size));
		for (const [at, pitch, much] of drops) if (t > at) out += much * Math.sin(6.2832 * pitch * (t - at) * (1 + 9 * (t - at))) * Math.exp(-(t - at) * 130);
		return loud * out;
	});
}

/** A small brass reel turning: one second of clicks that can go round and round. */
function reel() {
	const CLICKS = 15;
	return make(1, (t) => {
		const part = (t * CLICKS) % 1, s = part / CLICKS;
		return 0.17 * Math.min(s / 0.0006, 1) * (Math.sin(6.2832 * 2350 * s) * Math.exp(-s * 420) + 0.6 * Math.sin(6.2832 * 980 * s) * Math.exp(-s * 260) + 0.25 * random() * Math.exp(-s * 700));
	});
}

/** A plucked tongue of a kalimba: a round tone with a short bright start. */
function pluck(pitch, loud, seconds = 1.0) {
	return make(seconds, (t) => loud * Math.min(t / 0.003, 1) * (Math.sin(6.2832 * pitch * t) * Math.exp(-t * 5) + 0.22 * Math.sin(6.2832 * pitch * 2 * t) * Math.exp(-t * 9) + 0.12 * Math.sin(6.2832 * pitch * 5.4 * t) * Math.exp(-t * 45)));
}

const SOUNDS = {
	move: tap(620, 0.16, 0.08),
	click: tap(410, 0.42),
	tick: tap(900, 0.12, 0.06),
	back: tap(300, 0.4),
	open: sum(page(0.42, 2600, 5200, 0.7), later(tap(260, 0.14), 0.3)),
	close: sum(page(0.3, 4600, 1900, 0.65), later(tap(190, 0.34, 0.16), 0.2)),
	"../garden/pour": pour(2.4).map((x) => x * 2.1),
	save: sum(bell(587.33, 0.2), later(bell(880, 0.2), 0.13)),
	"../pets/dig": dig(1.6),
	"../fishing/cast": cast(),
	"../fishing/plop": splash(0.5, 0.12, 0.55),
	"../fishing/splash": splash(1.1, 1, 0.8),
	"../fishing/reel": reel(),
	"../fishing/caught": sum(bell(523.25, 0.17), later(bell(659.25, 0.17), 0.12), later(bell(783.99, 0.2), 0.24)),
	"../fishing/lost": sum(tap(240, 0.35, 0.16), later(tap(170, 0.35, 0.2), 0.13)),
	wrong: sum(tap(250, 0.34, 0.16), later(tap(205, 0.34, 0.2), 0.14)),
	solved: sum(tap(330, 0.3), later(pluck(440, 0.16), 0.08), later(pluck(554.37, 0.16), 0.19), later(pluck(659.25, 0.18), 0.3)),
	complete: sum(pluck(293.66, 0.15), later(pluck(440, 0.15), 0.14), later(pluck(587.33, 0.15), 0.28), later(sum(pluck(739.99, 0.15, 1.05), bell(880, 0.05).slice(0, 46000)), 0.42)),
};

fs.mkdirSync(OUT, { recursive: true });
fs.mkdirSync(OUT + "../garden", { recursive: true });
fs.mkdirSync(OUT + "../pets", { recursive: true });
fs.mkdirSync(OUT + "../fishing", { recursive: true });
for (const [name, s] of Object.entries(SOUNDS)) {
	const n = name.endsWith("reel") ? 0 : Math.round(0.006 * RATE); // no click at the end (the reel goes round)
	for (let i = 0; i < n; i++) s[s.length - 1 - i] *= i / n;
	const b = Buffer.alloc(44 + s.length * 2);
	b.write("RIFF", 0); b.writeUInt32LE(36 + s.length * 2, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
	b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(s.length * 2, 40);
	let peak = 0, power = 0;
	s.forEach((x, i) => { peak = Math.max(peak, Math.abs(x)); power += x * x; b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, x)) * 32767), 44 + i * 2); });
	fs.writeFileSync(OUT + name + ".wav", b);
	console.log(name.padEnd(6), (s.length / RATE).toFixed(2) + " s", "peak", peak.toFixed(2), "rms", Math.sqrt(power / s.length).toFixed(3));
}
