"""Makes the town map's walk mask, data/walkmasks/world_map.png (WalkMask: opaque is solid, transparent is walkable).

The roads are painted by hand in assets/map/town_map_roads.png, the size of the map picture: white is road, black is
everything else. The black crosswalk stripes painted on the roads count as road. Run from the project folder after
repainting the roads, then let Godot import the mask:
    python scripts/gen_world_map_mask.py [overlay.jpg]
The optional overlay is the map with the roads tinted, for checking by eye.
"""
import sys

import cv2
import numpy as np

MAP = "assets/map/town_map.webp"
ROADS = "assets/map/town_map_roads.png"
OUT = "data/walkmasks/world_map.png"
## Gaps in the white this small (the crosswalk stripes) are filled in.
STRIPE_FILL = 9


def main():
    painted = cv2.imread(ROADS, cv2.IMREAD_GRAYSCALE)
    road = np.where(painted > 128, 255, 0).astype(np.uint8)
    road = cv2.morphologyEx(road, cv2.MORPH_CLOSE, np.ones((STRIPE_FILL, STRIPE_FILL), np.uint8))
    mask = np.zeros((road.shape[0], road.shape[1], 4), np.uint8)
    mask[road == 0] = (0, 0, 0, 255)
    cv2.imwrite(OUT, mask)
    print("wrote %s (%d of %d pixels are road)" % (OUT, int((road > 0).sum()), road.size))
    if len(sys.argv) > 1:
        image = cv2.imread(MAP)
        tint = road > 0
        image[tint] = (0.45 * image[tint] + 0.55 * np.array([255, 0, 255])).astype(np.uint8)
        cv2.imwrite(sys.argv[1], image, [cv2.IMWRITE_JPEG_QUALITY, 85])


if __name__ == "__main__":
    main()
