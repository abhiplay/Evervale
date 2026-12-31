// The small old car of the opening film: a soft putter that goes round without a seam. Nothing recorded, only sums.
// node tools/compose_engine.mjs  ->  assets/audio/cutscenes/engine.wav (mono, 22050 Hz, 2 seconds)
import { mkdirSync, writeFileSync } from 'node:fs'

const RATE = 22050, SECONDS = 2, N = RATE * SECONDS
const out = new Float64Array(N)
let seed = 7
const noise = () => ((seed = (seed * 16807) % 2147483647) / 2147483647) * 2 - 1
// 52 strokes in the 2 seconds; every fourth a little stronger, as a small engine has it.
const STROKES = 52
for (let s = 0; s < STROKES; s++) {
  const from = Math.round((s * N) / STROKES + noise() * 25), loud = s % 4 === 0 ? 1 : 0.72 + 0.1 * noise()
  for (let i = 0; i < RATE * 0.16; i++) {
    const t = i / RATE
    const thump = Math.sin(2 * Math.PI * (62 + 40 * Math.exp(-t * 60)) * t) * Math.exp(-t * 38)
    const rattle = Math.sin(2 * Math.PI * 186 * t) * Math.exp(-t * 70) * 0.35
    out[(from + i + N) % N] += loud * (thump + rattle)
  }
}
// The tyres on the earth road: noise, made soft by going twice round the same circle.
const hiss = Float64Array.from({ length: N }, noise)
let low = 0
for (let round = 0; round < 2; round++) for (let i = 0; i < N; i++) { low += (hiss[i] - low) * 0.09; if (round) out[i] += low * 0.55 }
let soft = 0
for (let round = 0; round < 2; round++) for (let i = 0; i < N; i++) { soft += (out[i] - soft) * 0.22; if (round) out[i] = soft }
const peak = out.reduce((a, v) => Math.max(a, Math.abs(v)), 0)
const wav = Buffer.alloc(44 + N * 2)
wav.write('RIFF', 0); wav.writeUInt32LE(36 + N * 2, 4); wav.write('WAVEfmt ', 8); wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22)
wav.writeUInt32LE(RATE, 24); wav.writeUInt32LE(RATE * 2, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36); wav.writeUInt32LE(N * 2, 40)
for (let i = 0; i < N; i++) wav.writeInt16LE(Math.round((out[i] / peak) * 0.8 * 32767), 44 + i * 2)
mkdirSync('assets/audio/cutscenes', { recursive: true })
writeFileSync('assets/audio/cutscenes/engine.wav', wav)
