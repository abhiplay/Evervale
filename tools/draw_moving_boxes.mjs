// Draws the moving boxes and suitcases seen from slightly above, in Evervale's inked, warm look. node art.mjs <out folder>
import fs from "fs";
const out = process.argv[2];
let seed = 5; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const INK = "#2a160c";
const grad = (id, a, b, c) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset="0.55" stop-color="${b}"/><stop offset="1" stop-color="${c}"/></linearGradient>`;
const side = (id, a, b) => `<linearGradient id="${id}" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`;
const poly = (p, fill, extra = "") => `<path d="M${p.map((q) => q.join(" ")).join("L")}Z" fill="${fill}" ${extra}/>`;
const line = (p, w, c = INK, o = 1) => `<path d="M${p.map((q) => q.join(" ")).join("L")}" fill="none" stroke="${c}" stroke-width="${w}" stroke-opacity="${o}" stroke-linecap="round" stroke-linejoin="round"/>`;
function grain(x, y, w, h, n, c, o) { let s = ""; for (let i = 0; i < n; i++) { const a = x + rnd() * w, b = y + rnd() * h, l = 10 + rnd() * w * 0.25; s += line([[a, b], [Math.min(x + w, a + l), b + rnd() * 2 - 1]], 1.2 + rnd() * 1.6, c, o * (0.5 + rnd() * 0.5)); } return s; }
// w, h: the front face; t: how much of the top is seen; mark: what is on the front
function box(name, { w, h, t, tone, open, mark }) {
	const W = w + 24, H = h + t + 24, x = 12, y = 12 + t, k = t * 0.16; // the far edge is a little shorter
	const C = { a: ["#e7b777", "#cf9450", "#a86d34", "#f3cf96", "#dba661"], b: ["#d9a566", "#bd8245", "#93592a", "#e9c084", "#cb9452"], c: ["#efc78d", "#d8a565", "#b07c42", "#f8dcab", "#e5b776"] }[tone];
	const top = [[x + k, 12], [x + w - k, 12], [x + w, y], [x, y]];
	let s = `<defs>${grad("f", C[0], C[1], C[2])}${grad("t", C[4], C[3], C[3])}${side("g", "#ffe7b0", "#7a3f18")}</defs>`;
	s += `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="3" fill="url(#f)"/>` + `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="3" fill="url(#g)" fill-opacity="0.16"/>`;
	s += grain(x + 6, y + 6, w - 12, h - 12, 26, "#7a4a20", 0.2) + grain(x + 6, y + 6, w - 12, h * 0.4, 10, "#fff0cc", 0.25);
	s += poly(top, "url(#t)") + grain(x + k + 4, 16, w - 2 * k - 8, t - 8, 9, "#8d5a2a", 0.18);
	const m = x + w / 2, tw = w * 0.085;
	// the seam and the tape over it
	s += line([[x + k * 0.5, 12 + t * 0.5], [x + w - k * 0.5, 12 + t * 0.5]], 2.5, "#6b3d18", 0.7);
	s += poly([[m - tw * 0.92, 12], [m + tw * 0.92, 12], [m + tw, y], [m + tw, y + h * 0.26], [m - tw, y + h * 0.26], [m - tw, y]], "#f2dfae", 'fill-opacity="0.82"');
	s += line([[m - tw, y + 2], [m - tw, y + h * 0.26], [m - tw * 0.4, y + h * 0.24], [m, y + h * 0.27], [m + tw * 0.5, y + h * 0.24], [m + tw, y + h * 0.26], [m + tw, y + 2]], 2, "#9c7a3e", 0.8);
	s += line([[m - tw * 0.5, 16], [m - tw * 0.55, y + h * 0.18]], 3, "#fffbe6", 0.6);
	// the hand hole
	if (open) s += `<rect x="${x + w * 0.1}" y="${y + h * 0.2}" width="${w * 0.17}" height="${h * 0.1}" rx="${h * 0.05}" fill="#4a260f"/>`;
	s += mark(x, y, w, h);
	s += line([[x + 4, y + 4], [x + w - 4, y + 4]], 4, "#fff0c8", 0.55) + line([[x + w - 4, y + 8], [x + w - 4, y + h - 5]], 5, "#5d3212", 0.3) + line([[x + 5, y + h - 5], [x + w - 5, y + h - 5]], 7, "#4f280e", 0.35);
	s += line([[x, y], [x + w, y]], 4) + line([...top, top[0]], 6) + `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="3" fill="none" stroke="${INK}" stroke-width="6"/>`;
	save(name, W, H, s);
}
function save(name, W, H, s) { fs.writeFileSync(`${out}/${name}.svg`, `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${s}</svg>`); }
const ink2 = "#5a2f14";
const glass = (x, y, w, h) => { const a = x + w * 0.74, b = y + h * 0.42, u = h * 0.16; return line([[a - u, b - u], [a - u * 0.8, b + u * 0.5], [a, b + u], [a + u * 0.8, b + u * 0.5], [a + u, b - u], [a - u, b - u]], 5, "#a83a22") + line([[a, b + u], [a, b + u * 2.2]], 5, "#a83a22") + line([[a - u * 0.7, b + u * 2.3], [a + u * 0.7, b + u * 2.3]], 5, "#a83a22"); };
const arrows = (x, y, w, h) => [0.2, 0.32].map((f) => { const a = x + w * f, b = y + h * 0.5, u = h * 0.13; return line([[a, b + u * 2.2], [a, b - u]], 5, ink2, 0.85) + line([[a - u * 0.7, b], [a, b - u], [a + u * 0.7, b]], 5, ink2, 0.85); }).join("") + line([[x + w * 0.13, y + h * 0.85], [x + w * 0.39, y + h * 0.85]], 5, ink2, 0.85);
const label = (x, y, w, h) => { const a = x + w * 0.56, b = y + h * 0.44; return `<rect x="${a}" y="${b}" width="${w * 0.33}" height="${h * 0.36}" rx="2" fill="#fbf3dc" stroke="${ink2}" stroke-width="3"/>` + [0.28, 0.5, 0.72].map((f, i) => line([[a + 8, b + h * 0.36 * f], [a + w * [0.27, 0.23, 0.17][i], b + h * 0.36 * f]], 3.5, ink2, 0.75)).join(""); };
const heart = (x, y, w, h) => { const a = x + w * 0.24, b = y + h * 0.56, u = h * 0.15; return `<path d="M${a} ${b + u * 1.3}C${a - u * 2} ${b} ${a - u} ${b - u * 1.5} ${a} ${b - u * 0.4}C${a + u} ${b - u * 1.5} ${a + u * 2} ${b} ${a} ${b + u * 1.3}Z" fill="#b8452f" stroke="${ink2}" stroke-width="3"/>`; };
box("box_kitchen", { w: 236, h: 150, t: 92, tone: "a", open: true, mark: (...r) => glass(...r) });
box("box_books", { w: 200, h: 128, t: 84, tone: "b", mark: (...r) => label(...r) + arrows(...r) });
box("box_tall", { w: 190, h: 186, t: 80, tone: "c", mark: (...r) => arrows(...r) + glass(...r) });
box("box_small", { w: 168, h: 112, t: 74, tone: "a", mark: (...r) => heart(...r) + label(...r) });
// A suitcase standing on its long side: the front, a strip of its top, the handle, two belts and brass corners.
function suitcase(name, { w, h, t, c, belt }) {
	const hh = 34, W = w + 24, H = h + t + hh + 24, x = 12, y = 12 + hh + t, r = 22, m = x + w / 2;
	let s = `<defs>${grad("f", c[0], c[1], c[2])}${grad("t", c[1], c[0], c[3])}${side("g", "#ffe7b0", "#1c0a04")}</defs>`;
	s += `<path d="M${m - 34} ${y - t * 0.55}L${m - 30} ${y - t - 20}Q${m} ${y - t - 34} ${m + 30} ${y - t - 20}L${m + 34} ${y - t * 0.55}" fill="none" stroke="${INK}" stroke-width="17" stroke-linejoin="round" stroke-linecap="round"/><path d="M${m - 34} ${y - t * 0.55}L${m - 30} ${y - t - 20}Q${m} ${y - t - 34} ${m + 30} ${y - t - 20}L${m + 34} ${y - t * 0.55}" fill="none" stroke="${belt}" stroke-width="8" stroke-linejoin="round" stroke-linecap="round"/>`;
	s += `<path d="M${x + 14} ${y - t}H${x + w - 14}Q${x + w} ${y - t} ${x + w} ${y - t + 16}V${y + r}H${x}V${y - t + 16}Q${x} ${y - t} ${x + 14} ${y - t}Z" fill="url(#t)" stroke="${INK}" stroke-width="6"/>`;
	s += `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="url(#f)"/><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="url(#g)" fill-opacity="0.18"/>`;
	s += grain(x + 14, y + 14, w - 28, h - 28, 22, "#1c0a04", 0.13) + grain(x + 14, y + 12, w - 28, h * 0.3, 8, "#fff0cc", 0.2);
	s += `<rect x="${x + 11}" y="${y + 11}" width="${w - 22}" height="${h - 22}" rx="${r - 8}" fill="none" stroke="#f0d29a" stroke-width="2.5" stroke-opacity="0.55" stroke-dasharray="9 7"/>`;
	for (const f of [0.24, 0.76]) { const a = x + w * f; s += `<rect x="${a - 11}" y="${y - t}" width="22" height="${h + t}" fill="${belt}"/>` + line([[a - 11, y - t], [a - 11, y + h]], 3) + line([[a + 11, y - t], [a + 11, y + h]], 3) + line([[a - 5, y - t + 6], [a - 5, y + h - 6]], 2.5, "#ffe0a8", 0.4) + `<rect x="${a - 16}" y="${y + h * 0.3}" width="32" height="26" rx="5" fill="#e9b94e" stroke="${INK}" stroke-width="4"/><rect x="${a - 7}" y="${y + h * 0.3 + 8}" width="14" height="10" fill="${belt}" stroke="${INK}" stroke-width="2"/>`; }
	s += `<rect x="${m - 18}" y="${y - 6}" width="36" height="24" rx="5" fill="#f0c660" stroke="${INK}" stroke-width="4"/><circle cx="${m}" cy="${y + 7}" r="4" fill="${INK}"/>`;
	for (const [a, b, d, e] of [[x, y + h, 1, -1], [x + w, y + h, -1, -1]]) s += `<path d="M${a} ${b - 36}Q${a + d * 30} ${b - 32} ${a + d * 36} ${b}H${a + d * r}Q${a} ${b} ${a} ${b + e * r}Z" fill="#d9a441" stroke="${INK}" stroke-width="4"/>`;
	s += line([[x + r, y + h - 6], [x + w - r, y + h - 6]], 7, "#150702", 0.35) + line([[x + 4, y + 2], [x + w - 4, y + 2]], 3.5, INK, 0.9);
	s += `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="none" stroke="${INK}" stroke-width="6"/>`;
	save(name, W, H, s);
}
suitcase("suitcase_brown", { w: 216, h: 142, t: 40, c: ["#b4683a", "#8f4a26", "#612d16", "#c98250"], belt: "#4d2412" });
suitcase("suitcase_green", { w: 178, h: 120, t: 38, c: ["#5f8a72", "#3f6a55", "#274638", "#7ca68c"], belt: "#7a4322" });
