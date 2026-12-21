"""Cut sprites out of the source art sheets in art/source/ into assets/sprites/.

Each entry: name -> (sheet, (x0, y0, x1, y1), target_height_px).
The sheet background is removed by flood-filling from the crop border, then the
sprite is trimmed and resized to its in-game height.

Run from the repo root:  python3 tools/slice_sprites.py
Requires: pillow, numpy, scipy.
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

SRC = "art/source"
OUT = "assets/sprites"

SPRITES = {
    # Protagonist (characters sheet)
    "player_down": ("characters", (296, 31, 373, 150), 50),
    "player_up": ("characters", (410, 32, 479, 150), 50),
    "player_side": ("characters", (627, 34, 717, 150), 50),
    "player_walk_down": ("characters", (300, 163, 368, 267), 50),
    "player_walk_side1": ("characters", (400, 164, 476, 267), 50),
    "player_walk_side2": ("characters", (508, 165, 589, 267), 50),
    "player_walk_side3": ("characters", (617, 165, 701, 267), 50),
    # Hooded raider (Shade)
    "raider_down": ("characters", (1064, 698, 1158, 816), 48),
    "raider_up": ("characters", (1174, 700, 1265, 816), 48),
    "raider_side": ("characters", (1285, 698, 1355, 816), 48),
    "raider_walk1": ("characters", (1288, 829, 1358, 932), 48),
    "raider_walk2": ("characters", (1382, 829, 1460, 932), 48),
    # Shopkeeper (Tessa)
    "shopkeeper": ("characters", (1070, 391, 1141, 508), 46),
    # Buildings
    "house": ("town", (9, 92, 167, 302), 190),
    "shop": ("town", (509, 108, 648, 301), 170),
    "barn": ("town", (1235, 81, 1382, 301), 180),
    # Nature
    "tree_round": ("town", (18, 678, 108, 779), 64),
    "tree_big": ("town", (111, 594, 247, 768), 110),
    "tree_pine": ("town", (375, 587, 482, 776), 96),
    "tree_pine_small": ("town", (1157, 596, 1211, 683), 60),
    "tree_small": ("town", (1076, 703, 1140, 786), 56),
    "bush": ("town", (921, 677, 1004, 732), 30),
    "bush_round": ("town", (848, 662, 912, 733), 34),
    "flowers_a": ("town", (631, 795, 711, 840), 22),
    "flowers_b": ("town", (635, 845, 719, 889), 22),
    "flower_bush": ("town", (1146, 702, 1222, 788), 40),
    "stump": ("town", (836, 849, 880, 884), 18),
    "rocks": ("town", (960, 797, 1108, 862), 34),
    "pond": ("town", (886, 860, 1105, 1006), 130),
    "fence": ("town", (1375, 862, 1454, 907), 28),
    # Props
    "crate": ("town", (1237, 656, 1273, 699), 26),
    "barrel": ("town", (1317, 661, 1349, 699), 26),
    "well": ("town", (1456, 621, 1526, 725), 64),
    "lamp": ("town", (1388, 635, 1443, 731), 56),
    "signboard": ("town", (1345, 733, 1390, 792), 34),
    "blacksmith": ("town", (654, 41, 806, 301), 175),
    # Blacksmith NPC (Ronan)
    "smith": ("characters", (299, 695, 380, 816), 50),
    # Weapons, upright (blade/tip pointing up). Held in hand and shown in menus.
    "weapon_rusty_sword": ("weapons", (28, 133, 77, 290), 30),
    "weapon_steel_sword": ("weapons", (134, 127, 177, 291), 32),
    "weapon_dagger": ("weapons", (698, 450, 737, 572), 20),
    "weapon_spear": ("weapons", (996, 135, 1026, 298), 46),
    "weapon_axe": ("weapons", (657, 141, 729, 297), 32),
    "weapon_greatsword": ("weapons", (513, 106, 559, 294), 40),
    "weapon_bow": ("weapons", (19, 442, 70, 574), 30),
    # Shields
    "shield_buckler": ("weapons", (16, 726, 86, 830), 24),
    "shield_kite": ("weapons", (93, 725, 156, 828), 24),
    "shield_knight": ("weapons", (164, 717, 225, 830), 25),
    "shield_warden": ("weapons", (231, 717, 291, 830), 25),
}

# Ground textures: plain crops (no background removal), tiled with mirroring in-game.
# Background colour tolerance per sheet (characters have dark outlines close to the bg).
TOLERANCE = {"characters": 16, "town": 36, "weapons": 30}

TEXTURES = {
    "grass": ("town", (130, 805, 230, 880)),
    "dirt": ("town", (280, 806, 328, 854)),
}


# Building interiors: plain crops at native size (scaled up in-game). Collision
# boxes in scripts/main.gd are given in these images' pixel coordinates, so
# changing a box here means updating them too.
INTERIORS = {
    "interior_house": ("town", (17, 380, 163, 563)),
    "interior_shop": ("town", (501, 350, 645, 564)),
    "interior_barn": ("town", (1246, 346, 1385, 561)),
    "interior_smithy": ("town", (655, 345, 805, 570)),
}


def bg_color(a):
    dark = a[a.sum(2) < 150]
    return np.median(dark.reshape(-1, 3), axis=0)


def cut(img, box, bg, tol=48):
    a = np.asarray(img.crop(box).convert("RGB")).astype(int)
    near = np.abs(a - bg).sum(2) < tol
    lab, _ = ndimage.label(near)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    background = np.isin(lab, list(border))
    # Drop small specks that are disconnected from the main sprite.
    fg_lab, n = ndimage.label(~background)
    if n > 1:
        sizes = ndimage.sum(np.ones_like(fg_lab), fg_lab, range(1, n + 1))
        keep = [i + 1 for i, s in enumerate(sizes) if s >= max(sizes) * 0.04]
        background |= ~np.isin(fg_lab, keep)
    rgba = np.dstack([a, np.where(background, 0, 255)]).astype(np.uint8)
    out = Image.fromarray(rgba, "RGBA")
    return out.crop(out.getbbox())


def main():
    os.makedirs(OUT, exist_ok=True)
    sheets = {n: Image.open(f"{SRC}/{n}_sheet.png") for n in ("characters", "town", "weapons")}
    bgs = {n: bg_color(np.asarray(im.convert("RGB")).astype(int)) for n, im in sheets.items()}
    for name, (sheet, box, height) in SPRITES.items():
        spr = cut(sheets[sheet], box, bgs[sheet], TOLERANCE[sheet])
        w = max(1, round(spr.width * height / spr.height))
        spr.resize((w, height), Image.LANCZOS).save(f"{OUT}/{name}.png")
    for name, (sheet, box) in TEXTURES.items():
        tex = sheets[sheet].crop(box).convert("RGB")
        tex.resize((tex.width // 2, tex.height // 2), Image.LANCZOS).save(f"{OUT}/{name}.png")
    for name, (sheet, box) in INTERIORS.items():
        sheets[sheet].crop(box).convert("RGB").save(f"{OUT}/{name}.png")
    print(f"wrote {len(SPRITES) + len(TEXTURES) + len(INTERIORS)} images to {OUT}/")


if __name__ == "__main__":
    main()
