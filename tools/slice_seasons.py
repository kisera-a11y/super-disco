#!/usr/bin/env python3
"""Cuts the four-season sprites out of art/source/seasons_sheet.png.

Writes assets/sprites/seasons/<season>/<name>.png. The game uses one of those
in place of assets/sprites/<name>.png in that season (Game.season_texture);
sprites without a seasonal version get the stand-in season tint instead.

Each object is cut out of its box on the sheet (the sheet's dark background
taken away), then scaled to the size the game already uses for that sprite,
so swapping art doesn't change anything's footprint.

It also cuts the sheet's farm objects and tools that the game didn't have
yet (OBJECTS) into assets/sprites/.

Run: python3 tools/slice_seasons.py   (needs Pillow, NumPy and SciPy)
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/source/seasons_sheet.png"
OUT = ROOT / "assets/sprites/seasons"
SEASONS = ["spring", "summer", "fall", "winter"]

# name: (size in the game: height, or (width, height) to stretch to, boxes on
# the sheet for spring, summer, fall, winter; None = no art for that season).
SPRITES = {
    # Trees: big round tree, the smaller ones, winter pines.
    "tree_big": (110, [(652, 338, 739, 438), (822, 338, 911, 438), (912, 338, 1019, 438), (1021, 338, 1103, 438)]),
    "tree_round": (64, [(740, 443, 814, 504), (824, 443, 893, 504), (918, 443, 970, 504), (1034, 443, 1086, 504)]),
    "tree_small": (56, [(654, 443, 730, 504), (824, 443, 893, 504), (972, 443, 1018, 504), (1034, 443, 1086, 504)]),
    "tree_pine": (96, [None, None, None, (1103, 338, 1174, 438)]),
    "tree_pine_small": (60, [None, None, None, (1104, 443, 1154, 504)]),
    "sapling": (30, [(892, 448, 919, 504), (892, 448, 919, 504), (1018, 448, 1041, 504), None]),
    # Bushes and flowers.
    "bush": (30, [(713, 506, 767, 542), (870, 506, 937, 542), (943, 506, 997, 542), (1048, 506, 1112, 542)]),
    "flower_bush": (40, [(658, 506, 708, 542), (778, 506, 825, 542), (995, 506, 1042, 542), (1110, 506, 1162, 542)]),
    "bush_round": (34, [(10, 488, 54, 540), (166, 488, 210, 540), (320, 488, 364, 540), (476, 488, 520, 540)]),
    # Rocks and stumps.
    "rock_big": (26, [(12, 333, 72, 387), (178, 333, 230, 387), (333, 333, 382, 387), (483, 333, 530, 387)]),
    "rock_mid": (21, [(69, 340, 99, 387), None, (381, 340, 413, 387), (536, 340, 569, 387)]),
    "rock_small": (16, [(104, 388, 133, 430), None, (413, 388, 441, 430), (571, 388, 598, 430)]),
    "stump": (22, [(8, 383, 64, 432), (163, 383, 222, 432), (318, 383, 377, 432), (473, 383, 532, 432)]),
    # Fences, gates and stone walls: stretched to the old pieces' sizes, so
    # neighbouring fences still join up tile to tile.
    "fence_rail": ((42, 27), [(814, 73, 871, 131), (993, 73, 1051, 131), (1168, 73, 1226, 131), (1343, 73, 1406, 131)]),
    "fence_post": (27, [(885, 163, 913, 206), (1063, 163, 1093, 206), (1236, 163, 1264, 206), (1416, 163, 1450, 206)]),
    "gate_closed": ((42, 28), [(924, 120, 981, 163), (1098, 120, 1152, 163), (1270, 120, 1326, 163), (1458, 120, 1516, 163)]),
    "gate_open": ((35, 30), [(882, 120, 923, 163), (1060, 120, 1099, 163), (1236, 120, 1271, 163), (1416, 120, 1453, 163)]),
    "wall_rail": ((46, 30), [(814, 205, 871, 251), (993, 205, 1051, 251), (1168, 205, 1226, 251), (1343, 205, 1406, 251)]),
    "wall_post": ((38, 30), [(929, 205, 976, 251), (1103, 205, 1156, 251), (1280, 205, 1331, 251), (1460, 205, 1512, 251)]),
    # The farm ponds: stretched over the old pond's water.
    "pond": ((190, 105), [(533, 871, 673, 942), (677, 871, 810, 942), (816, 871, 950, 942), (952, 871, 1093, 942)]),
}

# Ground textures: a plain patch of each season's ground (from inside one of
# the sheet's tiles, away from its border), scaled down and blended with a
# half-shifted copy of itself so it repeats without seams.
# (The summer "rocks" on the sheet are mossy bushes, so summer rocks keep the
# tinted normal rocks.)
GROUND = {
    "grass": (0.75, [(277, 199, 329, 245), (277, 199, 329, 245), (476, 198, 527, 246), (673, 198, 724, 246)]),
}


# Farm objects and tools that the game didn't have yet (no seasons): written
# to assets/sprites/<name>.png. name: (height in the game, box on the sheet).
OBJECTS = {
    "prop_mailbox": (30, (1219, 596, 1261, 669)),
    "prop_lantern": (24, (1331, 594, 1369, 666)),
    "prop_hay": (26, (1446, 594, 1514, 669)),
    "prop_pot_blue": (26, (1046, 681, 1096, 763)),
    "prop_pot_pink": (26, (1099, 681, 1146, 763)),
    "prop_planter": (24, (1151, 678, 1212, 749)),
    "prop_mushroom": (13, (1221, 689, 1256, 737)),
    "butterfly_orange": (10, (1269, 688, 1319, 727)),
    "butterfly_yellow": (10, (1328, 688, 1376, 727)),
    "butterfly_blue": (10, (1386, 683, 1442, 726)),
    "cat_orange": (17, (1461, 678, 1509, 726)),
    "cat_ginger": (18, (1218, 746, 1264, 796)),
    "cat_grey": (18, (1276, 744, 1319, 796)),
    "cat_blue": (19, (1326, 739, 1373, 796)),
    "prop_pot": (11, (1049, 764, 1094, 796)),
    "prop_sack": (11, (1104, 764, 1143, 796)),
    "prop_vase": (14, (1149, 753, 1186, 796)),
    "prop_cart": (30, (1381, 739, 1449, 793)),
    "prop_shovel": (22, (1195, 373, 1229, 426)),
    "prop_rake": (22, (1243, 373, 1284, 429)),
    "prop_pickaxe": (18, (1335, 313, 1380, 364)),
    "prop_bucket_wood": (14, (1195, 495, 1238, 542)),
    "prop_bucket_metal": (14, (1245, 495, 1282, 542)),
}


# Upgraded tool icons for Ronan's forge: tool_<tool>_<tier>.png, the same size
# as the basic icon. A box cuts the sheet's art; None recolours the metal of
# the basic icon (the sheet has no iron or gold version of that tool).
TOOL_TIERS = {
    "hoe": ("tool_hoe", {"iron": None, "gold": None}),
    "can": ("tool_can", {"iron": (1418, 318, 1475, 366), "gold": (1386, 440, 1446, 490)}),
    "axe": ("tool_axe", {"iron": (1289, 312, 1333, 366), "gold": None}),
    "mallet": ("tool_mallet", {"iron": (1384, 372, 1428, 425), "gold": None}),
    "scythe": ("tool_scythe", {"iron": (1478, 312, 1525, 360), "gold": (1458, 440, 1520, 485)}),
}
# Metal colours for recoloured icons: (dark, light).
METALS = {"iron": ((70, 86, 112), (196, 214, 236)), "gold": ((150, 92, 20), (255, 222, 96))}


def recolour_metal(img, tier):
    """Repaints the grey (metal) pixels of an icon in iron or gold, keeping
    their light and shade. Wooden handles (warm colours) stay as they are."""
    a = np.array(img.convert("RGBA")).astype(float)
    rgb = a[..., :3]
    mx, mn = rgb.max(2), rgb.min(2)
    metal = (a[..., 3] > 0) & ((mx - mn) < 46) & (mx > 60)
    lum = rgb.mean(2) / 255.0
    lo, hi = (np.array(c, float) for c in METALS[tier])
    tone = lo[None, None, :] + (hi - lo)[None, None, :] * np.clip(lum * 1.25 - 0.1, 0, 1)[..., None]
    rgb[metal] = tone[metal]
    a[..., :3] = rgb
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def background_mask(a):
    """True where the sheet shows its dark navy background."""
    rgb = a[..., :3].astype(int)
    bg = np.array([14, 22, 40])
    return (np.abs(rgb - bg).sum(-1) < 70) & (rgb.sum(-1) < 160)


def cut(im, box, size):
    a = np.asarray(im.crop(box).convert("RGBA")).copy()
    solid = ~background_mask(a)
    solid = ndimage.binary_opening(solid, np.ones((2, 2)))
    lab, n = ndimage.label(solid)
    if n == 0:
        raise SystemExit(f"nothing found in {box}")
    sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    good = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
        # The sheet's thin panel borders aren't part of anything.
        if min(h, w) <= 5 and max(h, w) >= 3 * min(h, w):
            continue
        good.append(i)
    biggest = max(sizes[i] for i in good)
    keep = np.isin(lab, [i + 1 for i in good if sizes[i] >= biggest * 0.05])
    keep = ndimage.binary_fill_holes(keep)
    a[~keep, 3] = 0
    out = Image.fromarray(a)
    out = out.crop(out.getbbox())
    if isinstance(size, tuple):
        w, h = size
    else:
        h = size
        w = max(1, round(out.width * h / out.height))
    out = out.resize((w, h), Image.LANCZOS)
    o = np.asarray(out).copy()
    o[..., 3] = np.where(o[..., 3] > 110, 255, 0)
    return Image.fromarray(o)


def ground(im, box, scale):
    patch = im.crop(box).convert("RGB")
    patch = patch.resize((round(patch.width * scale), round(patch.height * scale)), Image.LANCZOS)
    a = np.asarray(patch).astype(np.float32)
    h, w = a.shape[:2]
    shifted = np.roll(np.roll(a, h // 2, 0), w // 2, 1)
    # Weight: 1 in the middle of the patch, 0 at its edges (where the shifted
    # copy is seamless instead).
    wy = 1.0 - np.abs(np.linspace(-1, 1, h))
    wx = 1.0 - np.abs(np.linspace(-1, 1, w))
    wgt = np.clip(np.minimum.outer(wy, wx) * 3.0, 0.0, 1.0)[..., None]
    out = a * wgt + shifted * (1.0 - wgt)
    return Image.fromarray(out.clip(0, 255).astype(np.uint8))


def main():
    im = Image.open(SRC).convert("RGB")
    count = 0
    for season in SEASONS:
        (OUT / season).mkdir(parents=True, exist_ok=True)
    for name, (size, boxes) in SPRITES.items():
        for season, box in zip(SEASONS, boxes):
            if box is None:
                continue
            cut(im, box, size).save(OUT / season / f"{name}.png")
            count += 1
    for name, (scale, boxes) in GROUND.items():
        for season, box in zip(SEASONS, boxes):
            ground(im, box, scale).save(OUT / season / f"{name}.png")
            count += 1
    for name, (size, box) in OBJECTS.items():
        cut(im, box, size).save(ROOT / "assets/sprites" / f"{name}.png")
    for tool, (base, tiers) in TOOL_TIERS.items():
        basic = Image.open(ROOT / "assets/sprites" / f"{base}.png")
        for tier, box in tiers.items():
            icon = cut(im, box, basic.height) if box else recolour_metal(basic, tier)
            icon.save(ROOT / "assets/sprites" / f"tool_{tool}_{tier}.png")
    print(f"wrote {count} seasonal sprites, {len(OBJECTS)} objects and {2 * len(TOOL_TIERS)} tool icons")


if __name__ == "__main__":
    main()
