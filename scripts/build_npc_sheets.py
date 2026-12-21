"""Makes the townsperson sprite sheets from the licensed RPG Maker files in NPC/ (see CLAUDE.md, licensed exception).

Each .rpgmvp file is an encrypted PNG: the first 16 bytes of its picture are XORed with a key. The key is recovered from
the PNG header, which is known. Every frame is then scaled so the figure is the same height in every animation, and set
in a frame of the same size with the feet on the bottom edge. Output per person:
  <slug>_idle.png  28 frames in one row (the front-facing idle)
  <slug>_walk.png  7 frames in each of 4 rows: down, left, right, up

Run: python scripts/build_npc_sheets.py   (from the project folder)
"""
import os
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "NPC"
OUT = ROOT / "assets" / "characters" / "npcs"
FRAME_W, FRAME_H = 97, 91
IDLE_COLUMNS, WALK_COLUMNS, ROWS = 28, 7, 4
PNG_HEADER = bytes([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52])
PEOPLE = {
    "henry": "Male Balding 1",
    "rose": "Female Casual Option A 1",
    "town_male_business_a": "Male Business A 2",
    "town_female_shorts": "Female Shorts 1",
    "cafe_female_casual": "Female Casual Option B 1",
    "cafe_male_casual": "Male Casual B 2",
    "bookshop_female_business": "Female Business Short Hair 1",
    "florist_male_business": "Male Business B 1",
    "library_hall_male_casual": "Male Casual B 1",
    "library_hall_female_sporty": "Female Sporty 1",
}


def decrypt(path):
    data = bytearray(path.read_bytes()[16:])
    key = bytes(a ^ b for a, b in zip(data[:16], PNG_HEADER))
    for i in range(16):
        data[i] ^= key[i]
    out = OUT / ("_tmp.png")
    out.write_bytes(bytes(data))
    image = Image.open(out).convert("RGBA")
    out.unlink()
    return image


def figure_height(frames):
    tops, bottoms = [], []
    for frame in frames:
        box = frame.getchannel("A").getbbox()
        if box:
            tops.append(box[1])
            bottoms.append(box[3])
    return max(bottoms) - min(tops)


def normalise(frames, scale):
    """Each frame scaled, then set in a FRAME_W x FRAME_H cell: centred on the figure, feet on the bottom edge."""
    cells = []
    for frame in frames:
        scaled = frame.resize((round(frame.width * scale), round(frame.height * scale)), Image.LANCZOS)
        box = scaled.getchannel("A").getbbox() or (0, 0, scaled.width, scaled.height)
        cell = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
        figure = scaled.crop(box)
        x = round((FRAME_W - figure.width) / 2)
        y = FRAME_H - figure.height
        cell.alpha_composite(figure, (x, max(0, y)))
        cells.append(cell)
    return cells


def cut(image, columns, rows, row_index=None):
    fw, fh = image.width // columns, image.height // rows
    rows_to_cut = range(rows) if row_index is None else [row_index]
    return [image.crop((c * fw, r * fh, (c + 1) * fw, (r + 1) * fh)) for r in rows_to_cut for c in range(columns)]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for slug, label in PEOPLE.items():
        idle = decrypt(SOURCE / ("$NPC-%s Idle@(28).rpgmvp" % label))
        walk = decrypt(SOURCE / ("$NPC-%s@(7).rpgmvp" % label))
        idle_frames = cut(idle, IDLE_COLUMNS, ROWS, row_index=0)
        walk_frames = cut(walk, WALK_COLUMNS, ROWS)
        # Each sheet's figure fills the frame height, so every animation shows the person at the same size.
        idle_cells = normalise(idle_frames, FRAME_H / figure_height(idle_frames))
        walk_cells = normalise(walk_frames, FRAME_H / figure_height(walk_frames))
        idle_sheet = Image.new("RGBA", (FRAME_W * IDLE_COLUMNS, FRAME_H), (0, 0, 0, 0))
        for i, cell in enumerate(idle_cells):
            idle_sheet.paste(cell, (i * FRAME_W, 0))
        walk_sheet = Image.new("RGBA", (FRAME_W * WALK_COLUMNS, FRAME_H * ROWS), (0, 0, 0, 0))
        for i, cell in enumerate(walk_cells):
            walk_sheet.paste(cell, ((i % WALK_COLUMNS) * FRAME_W, (i // WALK_COLUMNS) * FRAME_H))
        idle_sheet.save(OUT / ("%s_idle.png" % slug))
        walk_sheet.save(OUT / ("%s_walk.png" % slug))
        print(slug)


if __name__ == "__main__":
    main()
