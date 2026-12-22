"""Makes the farm's terrain tiles for each season, from the ground atlases
(art/source/ground/ground_<season>.png) and the ground tiles cut by
tools/slice_ground.py (run that first).

These are stand-ins until matching edge tiles are drawn (see
docs/asset_list.md): the edges between grass and dirt, cobblestone and water
are generated here from the plain tiles.

Writes, for each season, to assets/sprites/seasons/<season>/ (and the summer
set to assets/sprites/ as the fallback):

  terrain_dirt.png, terrain_cobble.png, terrain_water.png
      512 x 128: 16 edge shapes across, 4 variations down, 32 x 32 each. The
      game lays them on a grid shifted half a tile ("dual grid"): each tile
      sits where four map tiles meet, and its shape number says which of
      those four have the terrain (top-left 1, top-right 2, bottom-left 4,
      bottom-right 8). The 4 variations are the 4 quarters of the 64 px
      ground texture, so it repeats every two tiles without a seam.
  terrain_cliff.png
      160 x 32: cliff top (with its grass lip), cliff face, stairs, bridge
      (planks across), bridge (planks along).
  terrain_falls.png
      256 x 64: 4 frames of a waterfall two tiles wide.

Run: python3 tools/make_farm_terrain.py
"""
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from slice_ground import tile_boxes, seamless  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/source/ground"
OUT = ROOT / "assets/sprites"
T = 32

# Tile numbers on each atlas (see python3 tools/slice_ground.py --boxes).
# A season without its own tile borrows summer's (None).
PICKS = {
    "summer": {"cobble": 32, "water": 64, "cliff": 87, "stairs": 99, "bridge": 112, "falls": [74, 75, 76, 77]},
    "spring": {"cobble": 35, "water": 71, "cliff": None, "stairs": 104, "bridge": 113, "falls": None},
    "fall": {"cobble": 13, "water": 54, "cliff": 67, "stairs": 78, "bridge": 90, "falls": None},
    "winter": {"cobble": 7, "water": 30, "cliff": 56, "stairs": 52, "bridge": 67, "falls": [39, 40, 41, 42]},
}


def crop_frac(im, box, fx0, fy0, fx1, fy1):
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    return im.crop((round(x0 + w * fx0), round(y0 + h * fy0), round(x0 + w * fx1), round(y0 + h * fy1))).convert("RGBA")


def fill_texture(im, box):
    """A 64 px seamless texture from the middle of an atlas tile."""
    return seamless(crop_frac(im, box, 0.1, 0.1, 0.9, 0.9).resize((64, 64), Image.LANCZOS))


def masks():
    """The 16 edge shapes: a value per pixel that is over 0.5 where the
    terrain is. Corners are the middles of the four map tiles around this
    tile; the edge wanders a little inside the tile but meets its neighbours
    exactly at the tile's sides."""
    rng = np.random.default_rng(7)
    u = (np.arange(T) + 0.5) / T
    U, V = np.meshgrid(u, u)
    # Smooth wobble, zero at the tile's sides so neighbouring tiles line up.
    coarse = rng.uniform(-1, 1, (5, 5))
    wob = np.asarray(Image.fromarray(((coarse + 1) * 127.5).astype(np.uint8)).resize((T, T), Image.BICUBIC)).astype(float) / 127.5 - 1
    wob *= np.sin(np.pi * U) * np.sin(np.pi * V) * 0.16
    out = []
    for m in range(16):
        tl, tr, bl, br = (m >> 0) & 1, (m >> 1) & 1, (m >> 2) & 1, (m >> 3) & 1
        f = tl * (1 - U) * (1 - V) + tr * U * (1 - V) + bl * (1 - U) * V + br * U * V
        out.append(f + wob if 0 < m < 15 else f)
    return out


def edge_sheet(tex, kind):
    """16 shapes x 4 variations of `tex` (64 px) cut to the edge shapes."""
    t = np.asarray(tex).astype(float)
    sheet = np.zeros((T * 4, T * 16, 4))
    for v in range(4):
        # Tiles sit half a tile off the map grid: variation (i % 2, j % 2)
        # starts 48 or 16 px into the texture.
        ox = 48 if v % 2 == 0 else 16
        oy = 48 if v // 2 == 0 else 16
        part = np.roll(np.roll(t, -oy, 0), -ox, 1)[:T, :T]
        for m, f in enumerate(masks()):
            if m == 0:
                continue
            px = part.copy()
            inside = f > 0.5
            if kind == "water":
                rim = inside & (f < 0.53)
                foam = inside & (f >= 0.53) & (f < 0.6)
                px[foam, :3] = np.minimum(px[foam, :3] * 1.15 + 45, 255)
                px[rim, :3] = [52, 44, 34]
            elif kind == "dirt":
                rim = inside & (f < 0.56)
                px[rim, :3] *= 0.78
            else:
                rim = inside & (f < 0.535)
                px[rim, :3] = px[rim, :3] * 0.45 + 20
            px[..., 3] = np.where(inside, 255, 0)
            sheet[v * T:(v + 1) * T, m * T:(m + 1) * T] = px
    return Image.fromarray(sheet.clip(0, 255).astype(np.uint8), "RGBA")


def strip_seamless(img):
    """Makes a tile repeat side to side without a seam."""
    a = np.asarray(img).astype(float)
    n = a.shape[1]
    shifted = np.roll(a, n // 2, 1)
    d = np.minimum(np.arange(n), np.arange(n)[::-1]) / (n / 2)
    w = np.clip(d * 2.2, 0, 1)
    w = (w * w * (3 - 2 * w))[None, :, None]
    return Image.fromarray((a * w + shifted * (1 - w)).clip(0, 255).astype(np.uint8), "RGBA")


def opaque(img):
    a = np.asarray(img).copy()
    a[..., 3] = 255
    return Image.fromarray(a, "RGBA")


def make(season):
    picks = PICKS[season]
    im = Image.open(SRC / f"ground_{season}.png").convert("RGBA")
    boxes = tile_boxes(im)
    summer = Image.open(SRC / "ground_summer.png").convert("RGBA")
    sboxes = tile_boxes(summer)
    folder = OUT / "seasons" / season

    dirt = Image.open(folder / "dirt.png").convert("RGBA")
    edge_sheet(dirt, "dirt").save(folder / "terrain_dirt.png")
    edge_sheet(fill_texture(im, boxes[picks["cobble"]]), "cobble").save(folder / "terrain_cobble.png")
    edge_sheet(fill_texture(im, boxes[picks["water"]]), "water").save(folder / "terrain_water.png")

    def pick(name):
        return (im, boxes[picks[name]]) if picks[name] is not None else (summer, sboxes[PICKS["summer"][name]])

    cim, cbox = pick("cliff")
    # Cliff top: a thin grass lip over rock. Cliff face: rock down to its foot.
    lip = opaque(crop_frac(cim, cbox, 0.12, 0.02, 0.88, 0.3).resize((T, 10), Image.LANCZOS))
    rock = opaque(crop_frac(cim, cbox, 0.12, 0.36, 0.88, 0.66).resize((T, T - 10), Image.LANCZOS))
    top = Image.new("RGBA", (T, T))
    top.paste(rock, (0, 10))
    top.paste(lip, (0, 0))
    top = strip_seamless(top)
    face = strip_seamless(opaque(crop_frac(cim, cbox, 0.12, 0.5, 0.88, 0.95).resize((T, T), Image.LANCZOS)))
    sim, sbox = pick("stairs")
    stairs = opaque(crop_frac(sim, sbox, 0.3, 0.25, 0.7, 0.8).resize((T, T), Image.LANCZOS))
    bim, bbox = pick("bridge")
    planks = opaque(crop_frac(bim, bbox, 0.28, 0.15, 0.72, 0.6).resize((T, T), Image.LANCZOS))
    across = strip_seamless(planks)
    along = planks.transpose(Image.ROTATE_90)
    sheet = Image.new("RGBA", (T * 5, T))
    for i, tile in enumerate([top, face, stairs, across, along]):
        sheet.paste(tile, (i * T, 0))
    sheet.save(folder / "terrain_cliff.png")

    fim, fboxes, frames = (im, boxes, picks["falls"]) if picks["falls"] else (summer, sboxes, PICKS["summer"]["falls"])
    falls = Image.new("RGBA", (64 * 4, 64))
    for i, n in enumerate(frames):
        falls.paste(opaque(crop_frac(fim, fboxes[n], 0.2, 0.0, 0.8, 1.0).resize((64, 64), Image.LANCZOS)), (i * 64, 0))
    falls.save(folder / "terrain_falls.png")


def main():
    for season in PICKS:
        make(season)
    for name in ["terrain_dirt", "terrain_cobble", "terrain_water", "terrain_cliff", "terrain_falls"]:
        shutil.copy(OUT / "seasons/summer" / f"{name}.png", OUT / f"{name}.png")
    print("wrote farm terrain tiles for", ", ".join(PICKS))


if __name__ == "__main__":
    main()
