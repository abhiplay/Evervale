// Draws the supper things (the laid table, the stew pot) seen from above, in Evervale's inked, warm look. node draw_supper.mjs <out folder>
import fs from "fs";
const out = process.argv[2], INK = "#2a160c";
const g = (id, a, b) => `<radialGradient id="${id}" cx="0.4" cy="0.3" r="0.8"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></radialGradient>`;
const el = (x, y, a, b, f, w = 5) => `<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" fill="${f}" stroke="${INK}" stroke-width="${w}"/>`;
const save = (n, w, h, s) => fs.writeFileSync(`${out}/${n}.svg`, `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${s}</svg>`);
const line = (d, w, c) => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const bits = [[-18, -4, "#e07b2e"], [10, -7, "#e07b2e"], [-4, 4, "#6f9a3c"], [20, 3, "#d9b04a"], [-26, 5, "#6f9a3c"], [3, -10, "#d9b04a"]];
function bowl(x, y) {
	let s = `<ellipse cx="${x}" cy="${y + 12}" rx="62" ry="36" fill="#1c0d05" fill-opacity="0.35"/>` + el(x, y + 4, 58, 34, "url(#plate)") + `<path d="M${x - 44} ${y - 8}C${x - 40} ${y + 26} ${x + 40} ${y + 26} ${x + 44} ${y - 8}Z" fill="url(#bowl)" stroke="${INK}" stroke-width="5"/>` + el(x, y - 8, 44, 22, "#f6ead0") + el(x, y - 6, 36, 16, "#b4642a", 3);
	for (const [a, b, c] of bits) s += `<ellipse cx="${x + a}" cy="${y - 6 + b}" rx="6" ry="4" fill="${c}" stroke="#5a2f14" stroke-width="1.5"/>`;
	return s + line(`M${x + 72} ${y - 24}V${y + 26}`, 10, INK) + line(`M${x + 72} ${y - 24}V${y + 26}`, 5, "#e6e2d6") + `<ellipse cx="${x + 72}" cy="${y - 28}" rx="8" ry="12" fill="#e6e2d6" stroke="${INK}" stroke-width="4"/>`;
}
const glass = (x, y) => `<path d="M${x - 15} ${y - 34}L${x - 11} ${y + 8}H${x + 11}L${x + 15} ${y - 34}Z" fill="#a9452f" fill-opacity="0.85" stroke="${INK}" stroke-width="4"/>` + el(x, y - 34, 15, 7, "#cf7b55", 4) + line(`M${x - 8} ${y - 22}L${x - 6} ${y - 2}`, 3, "#ffd9b8");
const defs = `<defs>${g("plate", "#fffaf0", "#d8c49a")}${g("bowl", "#7fa7a0", "#3f6a66")}${g("loaf", "#efbd72", "#a9642a")}${g("pot", "#d9603f", "#7d2617")}</defs>`;
let board = `<rect x="208" y="74" width="120" height="58" rx="12" fill="#a8703a" stroke="${INK}" stroke-width="5"/>` + `<path d="M220 108C214 78 240 72 268 72C298 72 322 80 316 108C312 120 226 120 220 108Z" fill="url(#loaf)" stroke="${INK}" stroke-width="5"/>` + [242, 264, 286].map((x) => line(`M${x} 80L${x + 10} 100`, 4, "#fbe0ac")).join("");
save("laid_table", 520, 160, defs + bowl(96, 92) + board + bowl(394, 92) + glass(20, 60) + glass(500, 60));
save("stew_pot", 200, 150, defs + `<ellipse cx="100" cy="128" rx="74" ry="18" fill="#1c0d05" fill-opacity="0.4"/>` + line("M14 72H186", 20, INK) + line("M18 72H182", 10, "#8e2f1d") + `<path d="M30 56V104C34 136 166 136 170 104V56Z" fill="url(#pot)" stroke="${INK}" stroke-width="6"/>` + el(100, 56, 70, 32, "#e98a68", 6) + el(100, 58, 58, 24, "#b4642a", 4) + bits.map(([a, b, c]) => `<ellipse cx="${100 + a * 1.6}" cy="${58 + b * 1.3}" rx="9" ry="6" fill="${c}" stroke="#5a2f14" stroke-width="2"/>`).join("") + line("M128 60L172 14", 14, INK) + line("M128 60L172 14", 7, "#c98d4b"));
