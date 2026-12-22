"""ENV-001: the first environmental asset collection (grass and ground).

Cuts production tiles out of the two ENV-001 reference sheets
(art/source/env/env001_reference_labeled.png and env001_reference_tiles.png)
and builds them into game-ready, seamlessly tiling assets in
assets/env/env001/. The reference sheets are illustrations, not atlases: the
tiles sit in rounded frames with dark gaps, so each one is trimmed, scaled to
the 32 x 32 game grid and blended so that it joins its neighbours.

Outputs (all 32 x 32 game pixels per tile):

  ground_<material>.png   128 x 32: 4 variations of a ground fill. Every
                          variation has the same edges (a shared border made
                          from the material's first tile, made seamless), so
                          any variation can sit next to any other without a
                          seam. Materials: maintained, meadow, shaded, wild,
                          flowered, rocky, mossy, worn, dirt, cobble.
  blend_<material>.png    512 x 128: a material laid over maintained grass on
                          the half-tile-shifted "dual grid": 16 shapes across
                          (which of the 4 map tiles around the corner have it:
                          top-left 1, top-right 2, bottom-left 4,
                          bottom-right 8), 4 variations down. Grass-on-grass
                          blends have soft, ragged edges; dirt and cobble
                          paths have a crisp, ragged edge with grass
                          overhanging and a thin shadow inside.
  soil_dry.png, soil_wet.png   32 x 32: tilled and watered soil plots
                          (transparent rounded corners, so grass shows).
  overlay_<name>.png      small transparent decorations (grass tufts,
                          flowers, pebbles, reeds), drawn over the ground with
                          no collision.

Run: python3 tools/make_env001.py
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/source/env"
OUT = ROOT / "assets/env/env001"
T = 32
LABELED = "env001_reference_labeled.png"
TILES = "env001_reference_tiles.png"

# Each material: four source tiles (x0, y0, x1, y1) on the labeled sheet.
def quad(cols, rows):
    return [(c[0], r[0], c[1], r[1]) for r in rows for c in cols]

GRASS_ROWS = [(56, 141), (144, 234)]
MATERIALS = {
    "maintained": quad([(15, 111), (115, 212)], GRASS_ROWS),
    "meadow": quad([(231, 323), (327, 418)], GRASS_ROWS),
    "shaded": quad([(438, 528), (534, 623)], GRASS_ROWS),
    "wild": quad([(643, 735), (739, 831)], GRASS_ROWS),
    "flowered": quad([(851, 930), (935, 1012)], GRASS_ROWS),
    "rocky": quad([(1030, 1103), (1108, 1183)], GRASS_ROWS),
    "mossy": quad([(1203, 1280), (1286, 1362)], GRASS_ROWS),
    "worn": quad([(1380, 1452), (1456, 1525)], GRASS_ROWS),
    "dirt": quad([(15, 99), (104, 186)], [(302, 390), (395, 484)]),
    # The middle column and row of the cobblestone 3 x 3 (all stone).
    "cobble": quad([(435, 501), (505, 571)], [(365, 428), (432, 492)]),
}
# How each material meets the maintained grass under it.
BLEND = {
    "meadow": "soft", "shaded": "soft", "wild": "ragged", "flowered": "soft",
    "rocky": "soft", "mossy": "soft", "worn": "soft",
    "dirt": "path", "cobble": "path",
}
SOIL = {
    "soil_dry": (14, 556, 113, 650),
    "soil_wet": (991, 556, 1085, 650),
}
# Decorations: (name, sheet, box). The labeled sheet draws about 95 px per
# tile, the other about 73 px: both are scaled to 32 px per tile.
OVERLAYS = [
    ("tuft_clump_a", LABELED, (1189, 296, 1275, 353)),
    ("tuft_clump_b", LABELED, (1283, 299, 1370, 353)),
    ("tuft_clump_c", LABELED, (1263, 360, 1347, 405)),
    ("tuft_fern", LABELED, (1465, 296, 1522, 345)),
    ("tuft_tall_a", LABELED, (1289, 419, 1371, 482)),
    ("tuft_tall_b", LABELED, (1386, 425, 1451, 480)),
    ("rock_flowers", LABELED, (1381, 301, 1453, 351)),
    ("pebbles", LABELED, (1196, 372, 1251, 405)),
    ("flowers_white", LABELED, (1358, 354, 1432, 408)),
    ("flowers_yellow", LABELED, (1446, 351, 1523, 407)),
    ("flowers_pink", LABELED, (1192, 408, 1279, 482)),
    ("lavender", LABELED, (1465, 417, 1521, 482)),
    ("sprout_a", TILES, (1213, 707, 1282, 765)),
    ("sprout_b", TILES, (1295, 707, 1355, 764)),
    ("sprout_c", TILES, (1368, 709, 1430, 764)),
    ("shrub_low", TILES, (721, 790, 788, 840)),
    ("flowers_daisy", TILES, (802, 790, 871, 841)),
    ("flowers_buttercup", TILES, (883, 790, 950, 840)),
    ("flowers_marigold", TILES, (961, 789, 1035, 841)),
    ("grass_low", TILES, (1046, 789, 1122, 841)),
    ("grass_blades_a", TILES, (1135, 781, 1208, 842)),
    ("grass_blades_b", TILES, (1223, 780, 1300, 843)),
    ("reeds_a", TILES, (1313, 770, 1375, 844)),
    ("reeds_b", TILES, (1385, 773, 1446, 842)),
    ("flowers_blue", TILES, (1460, 779, 1522, 841)),
]
SHEET_TILE = {LABELED: 95.0, TILES: 73.0}
# The reference greens are brighter and more saturated than the characters
# and buildings: grass, its decorations and the soil are toned down a little
# (saturation, brightness).
GRADE = {"grass": (0.86, 0.92), "ground": (0.92, 0.96), "overlay": (0.9, 0.94)}
GRASS = {"maintained", "meadow", "shaded", "wild", "flowered", "rocky", "mossy", "worn"}
BG = np.array([9, 14, 22])


def sheet(name):
    return Image.open(SRC / name).convert("RGB")


def grade(img, kind):
    """Tones an image down: scales its saturation and brightness."""
    sat, val = GRADE[kind]
    rgba = img.convert("RGBA")
    alpha = rgba.getchannel("A")
    hsv = np.asarray(rgba.convert("RGB").convert("HSV")).astype(float)
    hsv[..., 1] *= sat
    hsv[..., 2] *= val
    out = Image.fromarray(hsv.clip(0, 255).astype(np.uint8), "HSV").convert("RGBA")
    out.putalpha(alpha)
    return out if img.mode == "RGBA" else out.convert("RGB")


def cut_tile(im, box, trim=5):
    x0, y0, x1, y1 = box
    return im.crop((x0 + trim, y0 + trim, x1 - trim, y1 - trim)).resize((T, T), Image.LANCZOS)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def tileable_noise(size, cells, seed):
    """Smooth noise in -1..1 that wraps at the tile's edges (the same values
    on opposite sides), so shapes built from it line up tile to tile."""
    rng = np.random.default_rng(seed)
    grid = rng.uniform(-1, 1, (cells, cells))
    u = np.arange(size) / size * cells
    i0 = np.floor(u).astype(int)
    f = u - i0
    f = f * f * (3 - 2 * f)
    i1 = (i0 + 1) % cells
    i0 = i0 % cells
    a = grid[np.ix_(i0, i0)] * (1 - f)[None, :] + grid[np.ix_(i0, i1)] * f[None, :]
    b = grid[np.ix_(i1, i0)] * (1 - f)[None, :] + grid[np.ix_(i1, i1)] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]


def make_seamless(a):
    """Blends a tile with itself shifted half a tile, so it wraps."""
    n = a.shape[0]
    shifted = np.roll(np.roll(a, n // 2, 0), n // 2, 1)
    d = np.minimum(np.arange(n), np.arange(n)[::-1]) / (n / 2)
    w1 = smoothstep(0.0, 0.6, d)
    w = np.minimum(w1[:, None], w1[None, :])[..., None]
    return a * w + shifted * (1 - w)


def shared_border_variants(tiles, seed):
    """Variations that all share one seamless border, so any two can touch."""
    arr = [np.asarray(t).astype(float) for t in tiles]
    border = make_seamless(arr[0])
    yy, xx = np.mgrid[0:T, 0:T]
    edge = np.minimum(np.minimum(xx, T - 1 - xx), np.minimum(yy, T - 1 - yy)).astype(float)
    wobble = tileable_noise(T, 4, seed) * 1.5
    w = smoothstep(1.5, 6.5, edge + wobble)[..., None]
    return [border * (1 - w) + a * w for a in arr]


def shape_fields():
    """For each of the 16 dual-grid shapes, a value per pixel that is over
    0.5 where the material is. Bilinear between the 4 corners, so it only
    depends on a side's two corners along that side: neighbouring tiles agree."""
    u = (np.arange(T) + 0.5) / T
    U, V = np.meshgrid(u, u)
    out = []
    for m in range(16):
        tl, tr, bl, br = m & 1, (m >> 1) & 1, (m >> 2) & 1, (m >> 3) & 1
        out.append(tl * (1 - U) * (1 - V) + tr * U * (1 - V) + bl * (1 - U) * V + br * U * V)
    return out


def blend_sheet(variants, kind, seed):
    """16 shapes x 4 variations of a material, transparent where it isn't."""
    coarse = tileable_noise(T, 4, seed) * 0.16
    fine = tileable_noise(T, 16, seed + 1) * 0.06
    sheet_px = np.zeros((T * 4, T * 16, 4))
    for v, tex in enumerate(variants):
        for m, f in enumerate(shape_fields()):
            if m == 0:
                continue
            g = f if m == 15 else f + coarse + fine
            px = np.zeros((T, T, 4))
            px[..., :3] = tex
            if kind == "path":
                inside = g > 0.5
                # A thin shadow just inside the edge, where the grass overhangs.
                shadow = inside & (g < 0.56)
                px[shadow, :3] *= 0.62
                px[inside & (g >= 0.56) & (g < 0.6), :3] *= 0.85
                px[..., 3] = np.where(inside, 255, 0)
            elif kind == "ragged":
                px[..., 3] = 255 * smoothstep(0.47, 0.53, g + fine * 1.5)
            else:
                px[..., 3] = 255 * smoothstep(0.4, 0.6, g)
            # Pixel art: no half-transparent speckle in the middle of a blend.
            px[..., 3] = np.where(px[..., 3] > 200, 255, np.where(px[..., 3] < 30, 0, px[..., 3]))
            sheet_px[v * T:(v + 1) * T, m * T:(m + 1) * T] = px
    return Image.fromarray(sheet_px.clip(0, 255).astype(np.uint8), "RGBA")


def key_background(im):
    """Alpha for a decoration on the sheets' dark background: background
    connected to the crop's border goes transparent (dark outlines stay)."""
    from scipy import ndimage
    a = np.asarray(im).astype(int)
    near = np.abs(a - BG).sum(2) < 45
    lab, _ = ndimage.label(near)
    edge_labels = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge_labels))
    rgba = np.zeros(a.shape[:2] + (4,), np.uint8)
    rgba[..., :3] = a
    rgba[..., 3] = np.where(bg, 0, 255)
    return Image.fromarray(rgba, "RGBA")


def scaled_overlay(im, scale):
    w, h = im.size
    size = (max(1, round(w * scale)), max(1, round(h * scale)))
    # Premultiply so the background colour doesn't bleed into the edges.
    a = np.asarray(im).astype(float)
    pre = a.copy()
    pre[..., :3] *= a[..., 3:4] / 255
    small = np.asarray(Image.fromarray(pre.astype(np.uint8), "RGBA").resize(size, Image.LANCZOS)).astype(float)
    alpha = small[..., 3:4]
    rgb = np.where(alpha > 0, small[..., :3] * 255 / np.maximum(alpha, 1), 0)
    out = np.concatenate([rgb, np.where(alpha > 110, 255, 0)], 2)
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def soil_tile(im, box):
    x0, y0, x1, y1 = box
    crop = im.crop((x0 + 2, y0 + 2, x1 - 2, y1 - 2))
    keyed = key_background(crop).resize((crop.size[0], crop.size[0]), Image.LANCZOS)
    return scaled_overlay(keyed, T / crop.size[0]).resize((T, T), Image.NEAREST)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    lab = sheet(LABELED)
    for i, (name, boxes) in enumerate(MATERIALS.items()):
        tiles = [grade(cut_tile(lab, b), "grass" if name in GRASS else "ground") for b in boxes]
        variants = shared_border_variants(tiles, seed=100 + i)
        strip = np.concatenate(variants, 1)
        Image.fromarray(strip.clip(0, 255).astype(np.uint8), "RGB").save(OUT / f"ground_{name}.png")
        if name in BLEND:
            blend_sheet(variants, BLEND[name], seed=200 + i).save(OUT / f"blend_{name}.png")
    for name, box in SOIL.items():
        grade(soil_tile(lab, box), "ground").save(OUT / f"{name}.png")
    sheets = {LABELED: lab, TILES: sheet(TILES)}
    for name, src, box in OVERLAYS:
        keyed = key_background(sheets[src].crop(box))
        grade(scaled_overlay(keyed, T / SHEET_TILE[src]), "overlay").save(OUT / f"overlay_{name}.png")
    print("wrote", len(list(OUT.glob("*.png"))), "files to", OUT.relative_to(ROOT))


if __name__ == "__main__":
    sys.exit(main())
