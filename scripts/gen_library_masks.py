"""Draws the library's walk masks (data/walkmasks/library_*.png) from the shapes in data/library.json.

A walk mask is opaque where the room is solid and transparent where Amelia can walk (scripts/walk_mask.gd). Each room's
mask starts solid; its walk rectangles are cleared, then its solid rectangles and ellipses (furniture footprints, plants)
are drawn back. A room with an unlocked variant (the right wing) gets a second mask from its mask_open_shapes.

The shapes are the source: change them in data/library.json and run this again. To refine a mask by hand instead, paint
the PNG over the room's picture and stop running this script for that room.

Run: python scripts/gen_library_masks.py   (from the project folder)
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SOLID = (0, 0, 0, 255)
CLEAR = (0, 0, 0, 0)


def draw(size, shapes):
    image = Image.new("RGBA", tuple(size), SOLID)
    pen = ImageDraw.Draw(image)
    for x, y, w, h in shapes.get("walk", []):
        pen.rectangle([x, y, x + w - 1, y + h - 1], fill=CLEAR)
    for x, y, w, h in shapes.get("solid", []):
        pen.rectangle([x, y, x + w - 1, y + h - 1], fill=SOLID)
    for x, y, w, h in shapes.get("ellipse", []):
        pen.ellipse([x, y, x + w - 1, y + h - 1], fill=SOLID)
    return image


def res_path(path):
    return ROOT / path.replace("res://", "")


def main():
    data = json.loads((ROOT / "data" / "library.json").read_text(encoding="utf-8"))
    for room_id, room in data["rooms"].items():
        out = res_path(room["mask"])
        out.parent.mkdir(parents=True, exist_ok=True)
        draw(room["size"], room["mask_shapes"]).save(out)
        print("wrote", out)
        if "unlocked" in room:
            out_open = res_path(room["unlocked"]["mask"])
            draw(room["size"], room["mask_open_shapes"]).save(out_open)
            print("wrote", out_open)


if __name__ == "__main__":
    main()
