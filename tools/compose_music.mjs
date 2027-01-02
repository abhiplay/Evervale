// Composes Evervale's music: every note is written here and every instrument is made from sums of waves, so nothing is borrowed.
// Run: node tools/compose_music.mjs <folder> [piece ...]     writes <folder>/<piece>.wav (32 kHz, stereo, 16 bit)
// Then: Godot --headless --path . -s res://tools/pack_music.gd -- <folder>     packs them into assets/audio/music/
// A piece ends where it began: what still rings after the last bar is laid over the first, so it repeats without a gap.
import fs from "fs";

const RATE = 32000;
const TAU = Math.PI * 2;

// ------------------------------------------------------------ notes

const STEP = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
const KINDS = {
	"": [0, 4, 7], m: [0, 3, 7], maj7: [0, 4, 7, 11], m7: [0, 3, 7, 10], 7: [0, 4, 7, 10], add9: [0, 4, 7, 14], madd9: [0, 3, 7, 14],
	sus2: [0, 2, 7], sus4: [0, 5, 7], 6: [0, 4, 7, 9], 5: [0, 7],
};
const pitchClass = (s) => (STEP[s[0]] + (s[1] === "#" ? 1 : s[1] === "b" ? -1 : 0) + 12) % 12;

export function note(name) {
	const m = name.match(/^([A-G][#b]?)(\d)$/);
	if (!m) throw new Error("not a note: " + name);
	return pitchClass(m[1]) + 12 * (Number(m[2]) + 1);
}

export function chord(text) {
	const m = text.match(/^([A-G][#b]?)([^/]*)(?:\/([A-G][#b]?))?$/);
	if (!m || !KINDS[m[2]]) throw new Error("not a chord: " + text);
	const root = pitchClass(m[1]);
	return { root, bass: m[3] ? pitchClass(m[3]) : root, tones: KINDS[m[2]].map((t) => (root + t) % 12) };
}

/** The chord's notes going up from `low`, `count` of them. */
function voicing(c, low, count) {
	const out = [];
	for (let n = low; out.length < count; n++) if (c.tones.includes(((n % 12) + 12) % 12)) out.push(n);
	return out;
}
const bassNote = (c, low) => low + ((c.bass - (low % 12) + 12) % 12);
const hertz = (n) => 440 * 2 ** ((n - 69) / 12);

// ------------------------------------------------------------ instruments: each returns one note as samples

let seed = 1;
const random = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1;
const samples = (seconds) => new Float32Array(Math.ceil(seconds * RATE));

export const PLAY = {
	/** A felt piano: soft hammer, overtones that are a little sharp and die sooner than the note. */
	piano(f, seconds, v) {
		const out = samples(Math.min(seconds + 1.6, 6));
		for (let k = 1; k <= 9; k++) {
			const fk = f * k * Math.sqrt(1 + 0.00035 * k * k);
			if (fk > 9000) break;
			const loud = (v * Math.exp(-0.55 * (k - 1)) * (k === 2 ? 1.1 : 1)) / 2.2;
			const fade = (0.55 + f / 900) * (1 + 0.45 * (k - 1));
			for (let i = 0; i < out.length; i++) {
				const t = i / RATE;
				const held = t > seconds ? Math.exp(-(t - seconds) * 5) : 1;
				out[i] += loud * held * Math.exp(-t * fade) * (Math.sin(TAU * fk * t) + 0.35 * Math.sin(TAU * fk * 1.0008 * t + k));
			}
		}
		let low = 0;
		for (let i = 0; i < RATE * 0.03; i++) {
			low += (random() - low) * 0.12;
			out[i] += low * v * 0.35 * Math.exp(-i / (RATE * 0.006));
		}
		return ease(out, 0.004);
	},
	/** A harp: a plucked string (Karplus and Strong), with a rounded pluck. */
	harp(f, seconds, v) {
		const out = samples(3.6);
		const period = RATE / f - 0.5;
		const size = Math.floor(period);
		const part = period - size;
		const line = new Float32Array(size + 1);
		let low = 0;
		for (let i = 0; i <= size; i++) line[i] = low += (random() - low) * 0.38;
		let mean = 0;
		for (const x of line) mean += x / line.length;
		let most = 0;
		for (let i = 0; i <= size; i++) most = Math.max(most, Math.abs((line[i] -= mean)));
		for (let i = 0; i <= size; i++) line[i] *= 0.42 / most; // every pluck as strong as the next
		const keep = Math.pow(0.001, 1 / (f * 3.4));
		let last = 0;
		for (let i = 0, p = 0; i < out.length; i++) {
			const a = line[p];
			const b = line[(p + 1) % (size + 1)];
			const now = a * part + b * (1 - part);
			line[p] = (now * 0.5 + last * 0.5) * keep;
			last = now;
			out[i] = now * v * 2.6;
			p = (p + 1) % (size + 1);
		}
		return ease(out, 0.002, 0.5);
	},
	/** A wooden flute: nearly one pure wave, a breath of air, a slow waver on long notes. */
	flute(f, seconds, v) {
		const out = samples(seconds + 0.25);
		let phase = 0;
		let air = 0;
		for (let i = 0; i < out.length; i++) {
			const t = i / RATE;
			const waver = Math.min(Math.max(t - 0.35, 0) * 1.6, 1);
			phase += (TAU * f * (1 + 0.0032 * waver * Math.sin(TAU * 4.7 * t))) / RATE;
			air += (random() - air) * 0.25;
			const swell = Math.min(t / 0.09, 1) * (t > seconds ? Math.max(1 - (t - seconds) / 0.25, 0) ** 2 : 1) * (0.86 + 0.14 * Math.sin(Math.min(t / seconds, 1) * Math.PI));
			out[i] = v * swell * (0.62 * Math.sin(phase) + 0.16 * Math.sin(2 * phase) + 0.07 * Math.sin(3 * phase) + 0.045 * air);
		}
		return out;
	},
	/** Strings far off: four slightly different saws, dulled, with a slow swell. */
	strings(f, seconds, v) {
		const out = samples(seconds + 1.1);
		const tune = [-0.0031, -0.0011, 0.0013, 0.0034];
		const phases = tune.map(() => Math.abs(random()));
		const dull = 1 - Math.exp((-TAU * Math.min(f * 2.4 + 250, 2200)) / RATE);
		let a = 0;
		let b = 0;
		for (let i = 0; i < out.length; i++) {
			const t = i / RATE;
			let x = 0;
			for (let k = 0; k < 4; k++) {
				phases[k] = (phases[k] + (f * (1 + tune[k] + 0.0012 * Math.sin(TAU * (0.21 + 0.07 * k) * t + k))) / RATE) % 1;
				x += phases[k] * 2 - 1;
			}
			a += (x - a) * dull;
			b += (a - b) * dull;
			const swell = Math.min(t / 0.9, 1) * (t > seconds ? Math.max(1 - (t - seconds) / 1.1, 0) : 1);
			out[i] = b * 0.2 * v * swell * swell;
		}
		return out;
	},
	/** Voices without words: a string sound through two of the hollows of an "oo". */
	voices(f, seconds, v) {
		const out = samples(seconds + 1.4);
		for (const [k, loud] of [[1, 1], [2, 0.42], [3, 0.16], [4, 0.05]]) {
			for (const off of [-0.0026, 0.0004, 0.003]) {
				const start = Math.abs(random()) * TAU;
				for (let i = 0; i < out.length; i++) {
					const t = i / RATE;
					const swell = Math.min(t / 1.2, 1) * (t > seconds ? Math.max(1 - (t - seconds) / 1.4, 0) : 1);
					out[i] += v * 0.17 * loud * swell * swell * Math.sin(TAU * f * k * (1 + off) * t + start + 0.05 * Math.sin(TAU * 4.3 * t + off * 900));
				}
			}
		}
		return out;
	},
	/** A small bell or music box. */
	bell(f, seconds, v) {
		const out = samples(4.5);
		for (const [k, loud, fade] of [[1, 0.5, 1.0], [2.76, 0.2, 2.2], [5.4, 0.09, 4.5], [2, 0.12, 1.6]]) {
			if (f * k > 11000) continue;
			for (let i = 0; i < out.length; i++) out[i] += v * loud * Math.exp((-i / RATE) * fade) * Math.sin((TAU * f * k * i) / RATE);
		}
		return ease(out, 0.003, 0.5);
	},
	/** A plucked bass. */
	bass(f, seconds, v) {
		const out = samples(Math.min(seconds, 2.2) + 0.3);
		for (let i = 0; i < out.length; i++) {
			const t = i / RATE;
			const held = Math.exp(-t * 1.5) * (t > seconds ? Math.exp(-(t - seconds) * 14) : 1);
			out[i] = v * held * (0.8 * Math.sin(TAU * f * t) + 0.3 * Math.exp(-t * 4) * Math.sin(TAU * 2 * f * t) + 0.12 * Math.exp(-t * 8) * Math.sin(TAU * 3 * f * t));
		}
		return ease(out, 0.006, 0.1);
	},
};

/** Takes the click off a note's start, and off its end. */
function ease(out, start, end = 0.15) {
	const a = Math.floor(start * RATE);
	const b = Math.floor(end * RATE);
	for (let i = 0; i < a; i++) out[i] *= i / a;
	for (let i = 0; i < b; i++) out[out.length - 1 - i] *= i / b;
	return out;
}

// ------------------------------------------------------------ the pieces
// chords: one for each bar. tune: note:beats, "-" is a rest. A section names the parts that play in it.
// arp: which of the chord's notes, one for each step of the bar ("." leaves it out).

const THEME = {
	chords: "D A/C# Bm7 Gadd9 D/F# Em7 Asus4 A G A/G F#m7 Bm Em7 G A D",
	tune: `A4:1.5 D5:.5 F#5:2 | E5:1 D5:.5 C#5:.5 A4:2 | D5:1.5 C#5:.5 B4:1 F#4:1 | B4:1 A4:3 |
		A4:1.5 D5:.5 F#5:1 A5:1 | G5:1.5 F#5:.5 E5:2 | D5:1 E5:1 A4:2 | C#5:3 A4:1 |
		B4:1 D5:1 G5:2 | F#5:.5 E5:.5 C#5:1 E5:2 | F#5:1 E5:.5 C#5:.5 A4:2 | D5:3 C#5:1 |
		B4:1.5 D5:.5 G5:1 F#5:1 | E5:1 D5:1 B4:2 | A4:1 D5:1 E5:1 C#5:1 | D5:4`,
};

export const PIECES = {
	// The theme alone at a piano: the cottage, evenings, Amelia and Oliver.
	home: {
		bpm: 66, beats: 4, room: 0.22,
		sections: [
			{ ...THEME, tuneOn: "piano:0.62", arp: "piano:0.24:50:0 2 3 4 3 2 3 2", bass: "piano:0.3:36:1", pad: "strings:0.10:50" },
			{ chords: "Gadd9 A Bm7 F#m7 Gadd9 D/F# Em7 A", tune: "D5:2 B4:2 | C#5:3 E5:1 | D5:2 F#5:2 | E5:2 C#5:2 | B4:2 D5:1 G5:1 | F#5:2 D5:2 | E5:1.5 D5:.5 B4:2 | A4:4", tuneOn: "piano:0.55", arp: "harp:0.20:55:0 1 2 3 2 1 2 1", bass: "piano:0.28:36:1", pad: "strings:0.13:50" },
		],
	},
	// A bright walk in three: the square, the garden, the front of the house.
	town: {
		bpm: 100, beats: 3, room: 0.2,
		sections: [
			{ chords: "G Em C D", arp: "harp:0.34:55:0 2 3 4 3 2", bass: "bass:0.34:36:1" },
			{ id: "a", chords: "G Em C D G Bm C D C D Bm Em Am D G G",
				tune: "D5:1 B4:.5 C5:.5 D5:1 | E5:2 D5:1 | C5:1 E5:1 G5:1 | F#5:2 D5:1 | G5:1 D5:1 B4:1 | D5:2 B4:1 | C5:.5 D5:.5 E5:1 C5:1 | A4:3 | E5:1 G5:1 E5:1 | D5:2 A4:1 | D5:1 F#5:1 D5:1 | B4:3 | C5:1 B4:.5 A4:.5 E5:1 | D5:1 C5:1 A4:1 | B4:1 A4:.5 B4:.5 G4:1 | G4:2 -:1",
				tuneOn: "flute:0.42", arp: "harp:0.30:55:0 2 3 4 3 2", bass: "bass:0.36:36:1" },
			{ chords: "Em Bm C G Am Em D D", tune: "G5:2 F#5:1 | F#5:1 D5:2 | E5:1 G5:1 E5:1 | D5:3 | C5:1 E5:1 A5:1 | G5:2 E5:1 | F#5:1 E5:1 D5:1 | A4:3", tuneOn: "piano:0.5", arp: "harp:0.22:55:0 2 3 4 3 2", bass: "bass:0.32:36:1", pad: "strings:0.13:52" },
			{ use: "a", tuneOn: "flute:0.36", echo: "bell:0.10:12", pad: "strings:0.13:52" },
		],
	},
	// Leaves and distance: the forest and the woods.
	woods: {
		bpm: 66, beats: 4, room: 0.34,
		sections: [
			{ chords: "Em Em7 Cmaj7 Cmaj7 G D Am7 Bm7", tune: "-:1 B4:1 E5:1 F#5:1 | G5:3 F#5:1 | E5:2 B4:2 | -:4 | -:1 D5:1 G5:1 B5:1 | A5:3 F#5:1 | E5:1.5 D5:.5 C5:2 | B4:4", tuneOn: "flute:0.34", arp: "harp:0.28:52:0 2 4 . 3 . 2 .", pad: "strings:0.13:47", bass: "bass:0.18:28:1" },
			{ chords: "Cmaj7 D Em Em Am7 Bm7 Em Em", tune: "E5:1 G5:1 B5:2 | A5:2 F#5:2 | G5:3 -:1 | -:4 | C5:1 E5:1 A5:2 | F#5:1 D5:1 B4:2 | E5:4 | -:4", tuneOn: "piano:0.42", arp: "harp:0.24:52:0 2 4 . 3 . 2 .", pad: "voices:0.15:47", bass: "bass:0.18:28:1" },
			{ chords: "G D/F# Em Cmaj7 Am7 Em D Em", tune: "B4:2 D5:2 | A4:3 -:1 | G4:1 B4:1 E5:2 | E5:1 D5:1 B4:2 | C5:2 E5:2 | B4:3 -:1 | A4:1 B4:1 D5:2 | E5:4", tuneOn: "flute:0.32", echo: "bell:0.06:12", arp: "harp:0.26:52:0 . 2 3 . 4 . 2", pad: "strings:0.14:47", bass: "bass:0.18:28:1" },
		],
	},
	// The theme turned dark and slow: the deep woods and the old garden.
	deep: {
		bpm: 54, beats: 4, room: 0.45,
		sections: [
			{ chords: "Bm Gmaj7 Em F#m Bm Gmaj7 Em F#sus4", tune: "F#4:1.5 B4:.5 D5:2 | C#5:1 B4:.5 A4:.5 F#4:2 | G4:1.5 B4:.5 E5:2 | C#5:4 | -:1 F#4:1 B4:1 D5:1 | F#5:2 D5:2 | E5:1 D5:1 B4:2 | B4:2 C#5:2", tuneOn: "bell:0.24", pad: "voices:0.26:47", bass: "strings:0.16:35:1" },
			{ chords: "Gmaj7 A Bm Bm Em7 Gmaj7 F#m Bm", tune: "-:4 | -:4 | F#5:3 E5:1 | D5:2 B4:2 | -:4 | -:2 B4:1 D5:1 | C#5:2 A4:2 | B4:4", tuneOn: "flute:0.26", arp: "harp:0.20:54:0 . 2 . 3 . 1 .", pad: "voices:0.22:47", bass: "strings:0.16:35:1" },
		],
	},
	// Wide and slow, in three: the lake, the beach, the lighthouse.
	coast: {
		bpm: 84, beats: 3, room: 0.34,
		sections: [
			{ chords: "A E/G# F#m7 Dadd9 A/C# Dadd9 E E", tune: "E5:3 | -:1 E5:1 B4:1 | C#5:2 A4:1 | A4:3 | C#5:1 E5:1 A5:1 | F#5:2 E5:1 | B4:3 | -:3", tuneOn: "piano:0.5", arp: "piano:0.2:49:0 1 2 3 4 3", pad: "strings:0.15:49", bass: "bass:0.2:33:1" },
			{ chords: "F#m7 Dadd9 A E F#m7 Dadd9 Bm7 E", tune: "A5:2 G#5:1 | F#5:2 E5:1 | E5:1 C#5:2 | B4:3 | A4:1 C#5:1 F#5:1 | E5:2 D5:1 | D5:1 C#5:1 B4:1 | B4:3", tuneOn: "flute:0.36", arp: "harp:0.24:49:0 1 2 3 4 3", pad: "strings:0.17:49", bass: "bass:0.2:33:1" },
			{ chords: "Dadd9 E C#m7 F#m Dadd9 A/C# Esus4 A", tune: "F#5:2 A5:1 | G#5:2 E5:1 | E5:1 G#5:1 B4:1 | C#5:3 | D5:1 F#5:1 E5:1 | C#5:3 | B4:1 A4:1 E5:1 | A4:3", tuneOn: "piano:0.5", echo: "flute:0.13:0", arp: "harp:0.24:49:0 1 2 3 4 3", pad: "strings:0.18:49", bass: "bass:0.2:33:1" },
			{ chords: "A Dadd9 A Dadd9", tune: "-:3 | -:2 E5:1 | C#5:3 | -:3", tuneOn: "bell:0.14", arp: "piano:0.2:49:0 1 2 3 4 3", pad: "strings:0.14:49", bass: "bass:0.18:33:1" },
		],
	},
	// A small waltz: the cafe, the shops, the library.
	indoors: {
		bpm: 96, beats: 3, room: 0.2,
		sections: [
			{ id: "a", chords: "C Am F G C Em F G Am Em F C Dm G C C", tune: "E5:1 G5:1 E5:1 | C5:2 E5:1 | A4:1 C5:1 F5:1 | D5:3 | E5:1 G5:1 C6:1 | B5:2 G5:1 | A5:1 G5:.5 F5:.5 C5:1 | D5:3 | C5:1 E5:1 A5:1 | G5:2 B4:1 | C5:1 A4:1 F5:1 | E5:3 | F5:1 E5:.5 D5:.5 A4:1 | B4:1 D5:1 G4:1 | C5:3 | -:3", tuneOn: "piano:0.5", arp: "piano:0.2:52:. 1 . 2 . 2", bass: "bass:0.32:36:1" },
			{ chords: "F G Em Am F C/E Dm7 G", tune: "A5:2 G5:1 | F5:1 D5:2 | G5:2 E5:1 | C5:3 | A4:1 C5:1 F5:1 | E5:2 C5:1 | D5:1 F5:1 A5:1 | G5:3", tuneOn: "flute:0.32", arp: "harp:0.26:52:0 1 2 3 2 1", bass: "bass:0.3:36:1", pad: "strings:0.1:52" },
			{ use: "a", tuneOn: "harp:0.46", pad: "strings:0.12:52" },
		],
	},
	// Hardly music at all: the cave and the temple.
	cave: {
		bpm: 48, beats: 4, room: 0.6,
		sections: [
			{ chords: "D5 D5 Bb5 C5 D5 G5 Bb5 A5", tune: "-:2 A5:2 | -:4 | -:1 F5:1 -:2 | E5:4 | -:4 | -:2 D5:1 Bb4:1 | -:4 | -:1 E5:1 A4:2", tuneOn: "bell:0.16", pad: "voices:0.16:45", bass: "strings:0.26:33:1" },
		],
	},
	// The theme with everyone in it: lantern evening and the ending.
	lantern: {
		bpm: 72, beats: 4, room: 0.3,
		sections: [
			{ ...THEME, tuneOn: "flute:0.36", arp: "harp:0.28:50:0 2 3 4 3 2 3 2", bass: "bass:0.28:36:2", pad: "strings:0.15:50" },
			{ ...THEME, tuneOn: "piano:0.55", echo: "strings:0.2:0", arp: "harp:0.28:50:0 2 3 4 3 2 3 2", bass: "bass:0.3:36:2", pad: "voices:0.2:50" },
		],
	},
	// Dust in the light: the library. The theme's own key, asked as a question.
	library: {
		bpm: 72, beats: 4, room: 0.38,
		sections: [
			{ id: "a", chords: "Bm7 Gmaj7 D A/C# Em7 Gmaj7 A Asus4", tune: "F#5:1.5 E5:.5 D5:2 | B4:3 D5:1 | A4:1 D5:1 F#5:2 | E5:3 -:1 | G5:1.5 F#5:.5 E5:1 B4:1 | D5:2 B4:2 | C#5:1 E5:1 A4:2 | -:4", tuneOn: "piano:0.46", arp: "harp:0.2:54:0 . 2 3 . 4 3 .", bass: "bass:0.2:35:1" },
			{ chords: "Gmaj7 A F#m7 Bm7 Em7 A D D", tune: "B4:1 D5:1 F#5:2 | E5:2 C#5:2 | A4:1 C#5:1 E5:2 | D5:3 -:1 | G4:1 B4:1 E5:1 D5:1 | C#5:2 A4:2 | D5:4 | -:4", tuneOn: "flute:0.26", arp: "piano:0.16:54:0 2 3 2 4 2 3 2", bass: "bass:0.2:35:1", pad: "strings:0.1:50" },
			{ use: "a", tuneOn: "bell:0.17", pad: "strings:0.11:50" },
		],
	},
	// Work that is never done: the farm, the mill and the camp. A country tune in four, with a bass that walks.
	farm: {
		bpm: 104, beats: 4, room: 0.16,
		sections: [
			{ id: "a", chords: "D G D A D G A D", tune: "F#5:.5 G5:.5 A5:1 F#5:1 D5:1 | B5:1 A5:.5 G5:.5 D5:2 | F#5:1 D5:.5 E5:.5 F#5:1 A5:1 | E5:3 A4:1 | D5:.5 E5:.5 F#5:1 A5:1 F#5:1 | G5:1 B5:1 A5:.5 G5:.5 E5:1 | C#5:1 E5:1 G5:1 E5:1 | D5:3 -:1", tuneOn: "flute:0.36", arp: "harp:0.28:55:0 2 3 2 4 2 3 2", bass: "bass:0.34:38:2" },
			{ chords: "Bm G D A G D Em7 A", tune: "D5:1 F#5:1 B5:2 | A5:1 G5:1 D5:2 | F#5:1 A5:1 D5:1 F#5:1 | E5:4 | G5:1.5 F#5:.5 G5:1 B5:1 | A5:2 F#5:2 | E5:1 G5:1 F#5:1 E5:1 | A4:3 -:1", tuneOn: "piano:0.44", arp: "harp:0.26:55:0 2 3 2 4 2 3 2", bass: "bass:0.32:38:2" },
			{ use: "a", tuneOn: "harp:0.5", echo: "flute:0.1:0" },
			{ use: "a", tuneOn: "flute:0.34", echo: "bell:0.07:12", pad: "strings:0.09:50" },
		],
	},
	// Still water under trees: the lake, the riverbank, the mountain trail.
	lake: {
		bpm: 63, beats: 4, room: 0.42,
		sections: [
			{ chords: "Fmaj7 C/E Dm7 Bb F/A Gm7 C Csus4", tune: "A4:2 C5:2 | G4:3 C5:1 | F5:1.5 E5:.5 D5:2 | F5:4 | C5:1 F5:1 A5:2 | G5:1 F5:1 D5:2 | E5:3 C5:1 | -:4", tuneOn: "flute:0.28", arp: "harp:0.24:53:0 1 2 3 4 3 2 1", pad: "strings:0.1:48", bass: "bass:0.18:33:1" },
			{ chords: "Dm7 Bb F C Bb F/A Gm7 C", tune: "F5:2 A5:2 | G5:1 F5:1 D5:2 | C5:3 F4:1 | G4:4 | D5:1 F5:1 Bb5:2 | A5:2 F5:2 | D5:1.5 F5:.5 G5:2 | E5:4", tuneOn: "piano:0.44", arp: "harp:0.22:53:0 1 2 3 4 3 2 1", pad: "voices:0.12:48", bass: "bass:0.18:33:1" },
			{ chords: "Fmaj7 Bb Fmaj7 Bb Dm7 Gm7 C F", tune: "-:2 A5:2 | F5:3 -:1 | -:1 C5:1 E5:2 | D5:4 | A4:1 D5:1 F5:2 | Bb4:2 D5:2 | C5:2 E5:1 G4:1 | F4:4", tuneOn: "bell:0.15", arp: "piano:0.17:53:0 2 4 3 2 3 4 2", pad: "strings:0.12:48", bass: "bass:0.16:33:1" },
		],
	},
	// Something very old that still listens: the temple, outside and in.
	temple: {
		bpm: 50, beats: 4, room: 0.62,
		sections: [
			{ chords: "E5 E5 Cmaj7 D E5 Am7 Cmaj7 Bsus4", tune: "-:4 | -:1 B4:1 E5:2 | G5:2 E5:2 | F#5:4 | -:2 E5:1 F#5:1 | G5:1.5 E5:.5 C5:2 | B4:4 | -:4", tuneOn: "flute:0.2", pad: "voices:0.24:47", bass: "strings:0.18:28:1" },
			{ chords: "Am7 Em Cmaj7 G D Em Cmaj7 D", tune: "C5:1 E5:1 A5:2 | G5:3 -:1 | E5:1 G5:1 B5:2 | D5:4 | -:1 A4:1 D5:1 F#5:1 | E5:4 | -:2 G5:1 E5:1 | F#5:2 D5:2", tuneOn: "bell:0.17", arp: "harp:0.15:52:0 . . 2 . . 3 .", pad: "voices:0.22:47", bass: "strings:0.17:28:1" },
		],
	},
};

// ------------------------------------------------------------ playing them

export function tune(text) {
	return text.split("|").map((bar) => bar.trim().split(/\s+/).map((t) => {
		const [name, beats] = t.split(":");
		return { n: name === "-" ? null : note(name), beats: Number(beats) };
	}));
}

/** Every section with what it borrows from another filled in. */
export function sections(piece) {
	return piece.sections.map((s) => {
		const all = s.use ? { ...piece.sections.find((o) => o.id === s.use), ...s } : s;
		return { ...all, bars: all.chords.split(" ").map(chord), melody: all.tune ? tune(all.tune) : [] };
	});
}

function render(piece, id) {
	seed = [...id].reduce((a, c) => a * 31 + c.charCodeAt(0), 7) >>> 0;
	const beat = 60 / piece.bpm;
	const bar = beat * piece.beats;
	const parts = sections(piece);
	const length = Math.round(parts.reduce((a, s) => a + s.bars.length, 0) * bar * RATE);
	const dry = [new Float32Array(length), new Float32Array(length)];
	const made = new Map();
	const play = (instrument, n, at, seconds, v, side) => {
		// The hand is never quite even: a little early or late, a little softer or louder.
		const key = `${instrument} ${n} ${seconds.toFixed(3)}`;
		if (!made.has(key)) made.set(key, []);
		const takes = made.get(key);
		if (takes.length < 2) takes.push(PLAY[instrument](hertz(n), seconds, 1));
		const sound = takes[Math.floor(Math.abs(random()) * takes.length)];
		const loud = v * (1 + 0.1 * random());
		const from = Math.round((at + 0.007 * random()) * RATE) + length;
		const left = loud * Math.cos(((side + 1) * Math.PI) / 4);
		const right = loud * Math.sin(((side + 1) * Math.PI) / 4);
		for (let i = 0; i < sound.length; i++) {
			const p = (from + i) % length;
			dry[0][p] += sound[i] * left;
			dry[1][p] += sound[i] * right;
		}
	};
	let start = 0;
	for (const s of parts) {
		s.bars.forEach((c, b) => {
			const at = start + b * bar;
			const next = s.bars[b + 1];
			if (s.pad) {
				const [who, v, low] = s.pad.split(":");
				voicing(c, Number(low), 4).forEach((n, k) => play(who, n, at, bar, Number(v), [-0.6, 0.5, -0.25, 0.65][k]));
			}
			if (s.bass) {
				const [who, v, low, times] = s.bass.split(":");
				for (let k = 0; k < Number(times); k++) play(who, bassNote(c, Number(low)), at + (k * bar) / times, (bar / times) * 0.95, Number(v), 0);
			}
			if (s.arp) {
				const [who, v, low, order] = s.arp.split(":");
				const steps = order.split(" ");
				const notes = voicing(c, Number(low), 5);
				steps.forEach((k, i) => {
					if (k !== ".") play(who, notes[Number(k)], at + (i * bar) / steps.length, bar / steps.length, Number(v) * (i === 0 ? 1.15 : 0.9), who === "harp" ? 0.35 : -0.2);
				});
			}
			let t = at;
			for (const { n, beats } of s.melody[b] ?? []) {
				if (n !== null) {
					const [who, v] = s.tuneOn.split(":");
					// The last bar slows a breath and the first beat leans.
					play(who, n, t, beats * beat * 0.97, Number(v) * (t === at ? 1.05 : 0.95) * (next ? 1 : 0.9), -0.08);
					if (s.echo) {
						const [other, ev, up] = s.echo.split(":");
						play(other, n + Number(up), t, beats * beat, Number(ev), 0.3);
					}
				}
				t += beats * beat;
			}
		});
		start += s.bars.length * bar;
	}
	return finish(echoes(dry, piece.room));
}

/** The room the music is played in: eight crossed echoes. Run round twice, so the end already rings when the piece starts. */
export function echoes(dry, wet) {
	const n = dry[0].length;
	const times = [1031, 1171, 1303, 1459, 1613, 1787, 1949, 2111];
	const lines = times.map((t) => new Float32Array(t));
	const at = times.map(() => 0);
	const soft = times.map(() => 0);
	const keep = times.map((t) => Math.pow(0.001, t / RATE / (1.4 + wet * 3)));
	const out = [new Float32Array(n), new Float32Array(n)];
	const from = Math.max(0, n - RATE * 6);
	for (let i = from - n; i < n; i++) {
		const p = (i + n) % n;
		const heard = lines.map((l, k) => (soft[k] += (l[at[k]] - soft[k]) * 0.42));
		const sum = heard.reduce((a, x) => a + x, 0) / 4;
		for (let k = 0; k < 8; k++) {
			lines[k][at[k]] = (heard[k] - sum) * keep[k] + (k % 2 ? dry[1][p] : dry[0][p]) * 0.35;
			at[k] = (at[k] + 1) % times[k];
		}
		if (i >= 0) {
			out[0][i] = dry[0][i] + wet * (heard[0] + heard[2] + heard[4] + heard[6]);
			out[1][i] = dry[1][i] + wet * (heard[1] + heard[3] + heard[5] + heard[7]);
		}
	}
	return out;
}

/** The same loudness for every piece, with the peaks rounded instead of cut. */
function finish(both) {
	let sum = 0;
	for (const side of both) for (const x of side) sum += x * x;
	const gain = 0.085 / Math.sqrt(sum / (both[0].length * 2));
	for (const side of both) for (let i = 0; i < side.length; i++) {
		const x = side[i] * gain;
		side[i] = Math.abs(x) < 0.5 ? x : Math.sign(x) * (0.5 + 0.4 * Math.tanh((Math.abs(x) - 0.5) / 0.4));
	}
	return both;
}

export function wav([left, right]) {
	const b = Buffer.alloc(44 + left.length * 4);
	b.write("RIFF", 0); b.writeUInt32LE(36 + left.length * 4, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(2, 22);
	b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 4, 28); b.writeUInt16LE(4, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(left.length * 4, 40);
	for (let i = 0; i < left.length; i++) {
		b.writeInt16LE(Math.round(left[i] * 32767), 44 + i * 4);
		b.writeInt16LE(Math.round(right[i] * 32767), 46 + i * 4);
	}
	return b;
}

if (process.argv[1]?.endsWith("compose_music.mjs")) {
	const [folder, ...wanted] = process.argv.slice(2);
	fs.mkdirSync(folder, { recursive: true });
	for (const id of wanted.length ? wanted : Object.keys(PIECES)) {
		const both = render(PIECES[id], id);
		fs.writeFileSync(`${folder}/${id}.wav`, wav(both));
		console.log(id, (both[0].length / RATE).toFixed(1) + " s");
	}
}
