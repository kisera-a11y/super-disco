"""Cuts the farm's ground tiles from the four seasonal ground atlases.

The atlases (art/source/ground/ground_<season>.png) are tiles on a white
background. Each tile is found by its colour, its ragged edge is trimmed off
and it's shrunk to the game's tile size.

Writes assets/sprites/seasons/<season>/<name>.png for grass, dirt (roads and
paths), soil_dry and soil_wet (tilled soil), and copies the summer set to
assets/sprites/<name>.png as the fallback.

Run: python3 tools/slice_ground.py
To use a different tile, change its number in PICKS. Run with --boxes to
write numbered maps of each atlas to art/source/ground/numbered_<season>.png.
"""
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/source/ground"
OUT = ROOT / "assets/sprites"

# Tile numbers on each atlas (see --boxes). A soil_wet of None means the dry
# soil is darkened instead: fall and winter have no plain watered soil, and
# summer's (57) is too close to its dry soil to tell apart.
PICKS = {
    "summer": {"grass": 0, "dirt": 16, "soil_dry": 49, "soil_wet": None},
    "spring": {"grass": 0, "dirt": 17, "soil_dry": 51, "soil_wet": 56},
    "fall": {"grass": 0, "dirt": 5, "soil_dry": 39, "soil_wet": None},
    "winter": {"grass": 0, "dirt": 5, "soil_dry": 16, "soil_wet": None},
}
# Tiles turned a quarter so their furrows run across like the others.
TURN = {("winter", "soil_dry")}
# Game size of each ground texture. Grass and dirt repeat over large areas,
# so they're cut bigger (two tiles across) to repeat less often.
SIZES = {"grass": 64, "dirt": 64, "soil_dry": 32, "soil_wet": 32}
# How much of each edge to trim (as a share of the tile): the ragged outline,
# and for soil the grass edging round the plot.
TRIM = {"grass": 0.09, "dirt": 0.12, "soil_dry": 0.15, "soil_wet": 0.15}


def tile_boxes(im):
    a = np.asarray(im.convert("RGB")).astype(int)
    background = (a.min(2) > 215) & ((a.max(2) - a.min(2)) < 18)
    solid = ndimage.binary_opening(~background, iterations=2)
    labels, _ = ndimage.label(solid)
    boxes = [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in ndimage.find_objects(labels)
             if s[0].stop - s[0].start > 40 and s[1].stop - s[1].start > 40]
    boxes.sort(key=lambda b: (b[1] // 60, b[0]))
    return boxes


def cut(im, box, size, trim):
    x0, y0, x1, y1 = box
    # The square middle of the tile, without its ragged edge.
    side = min(x1 - x0, y1 - y0)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    half = side * (0.5 - trim)
    part = im.crop((round(cx - half), round(cy - half), round(cx + half), round(cy + half)))
    return part.convert("RGBA").resize((size, size), Image.LANCZOS)


def seamless(tile):
    """Makes the tile repeat without a visible seam: near its edges it fades
    into a copy of itself shifted by half, whose edges meet up."""
    a = np.asarray(tile).astype(float)
    n = a.shape[0]
    shifted = np.roll(np.roll(a, n // 2, 0), n // 2, 1)
    d = np.minimum(np.arange(n), np.arange(n)[::-1]) / (n / 2)  # 0 at edges, 1 mid
    w = np.clip(np.minimum.outer(d, d) * 2.2, 0, 1)[..., None]
    w = w * w * (3 - 2 * w)
    return Image.fromarray((a * w + shifted * (1 - w)).clip(0, 255).astype(np.uint8), "RGBA")


def darken(tile):
    """Watered soil from dry soil: darker and a little cooler."""
    a = np.asarray(tile).astype(float)
    a[..., :3] *= np.array([0.66, 0.68, 0.76])
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


def main():
    for season, picks in PICKS.items():
        im = Image.open(SRC / f"ground_{season}.png")
        boxes = tile_boxes(im)
        if "--boxes" in sys.argv:
            out = im.convert("RGB")
            d = ImageDraw.Draw(out)
            for i, b in enumerate(boxes):
                d.rectangle(b, outline=(255, 0, 255))
                d.text((b[0] + 3, b[1] + 3), str(i), fill=(255, 255, 0), stroke_width=2, stroke_fill=(0, 0, 0))
            out.save(SRC / f"numbered_{season}.png")
        folder = OUT / "seasons" / season
        folder.mkdir(parents=True, exist_ok=True)
        for name, number in picks.items():
            source = "soil_dry" if number is None else name
            tile = cut(im, boxes[picks[source]], SIZES[name], TRIM[name])
            if (season, source) in TURN:
                tile = tile.transpose(Image.ROTATE_90)
            if number is None:
                tile = darken(tile)
            seamless(tile).save(folder / f"{name}.png")
    for name in SIZES:
        shutil.copy(OUT / "seasons/summer" / f"{name}.png", OUT / f"{name}.png")
    print("wrote ground tiles for", ", ".join(PICKS))


if __name__ == "__main__":
    main()
