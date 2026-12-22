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
    "cottage_blue": ("town", (181, 100, 331, 301), 140),
    "stable": ("town", (1386, 78, 1522, 299), 170),
    "inn": ("town", (345, 63, 501, 304), 196),
    "church": ("town", (816, 35, 945, 298), 214),
    "windmill": ("town", (958, 35, 1083, 304), 216),
    # Blacksmith NPC (Ronan)
    "smith": ("characters", (299, 695, 380, 816), 50),
    # Townsfolk: standing facing down/up, side (faces left) and a walking frame.
    "npc_lila_down": ("characters", (1065, 33, 1140, 154), 50),
    "npc_lila_up": ("characters", (1178, 36, 1243, 153), 50),
    "npc_lila_side": ("characters", (1282, 33, 1341, 154), 50),
    "npc_lila_walk": ("characters", (1275, 165, 1350, 268), 46),
    "npc_ardan_down": ("characters", (293, 388, 374, 502), 52),
    "npc_ardan_up": ("characters", (404, 391, 476, 502), 52),
    "npc_ardan_side": ("characters", (509, 391, 569, 502), 52),
    "npc_ardan_walk": ("characters", (403, 519, 479, 640), 54),
    "npc_tessa_down": ("characters", (1072, 392, 1139, 507), 46),
    "npc_tessa_up": ("characters", (1072, 392, 1139, 507), 46),
    "npc_tessa_side": ("characters", (1177, 527, 1241, 643), 46),
    "npc_tessa_walk": ("characters", (1265, 525, 1348, 643), 46),
    "npc_ronan_down": ("characters", (300, 696, 379, 814), 50),
    "npc_ronan_up": ("characters", (408, 696, 483, 814), 50),
    "npc_ronan_side": ("characters", (402, 828, 484, 942), 50),
    "npc_ronan_walk": ("characters", (520, 831, 594, 942), 48),
    # Dialogue portraits (the painted busts, without their name banners).
    "portrait_player": ("characters", (17, 6, 272, 285), 150),
    "portrait_lila": ("characters", (772, 13, 1041, 285), 150),
    "portrait_ardan": ("characters", (11, 368, 274, 605), 150),
    "portrait_tessa": ("characters", (789, 367, 1041, 605), 150),
    "portrait_ronan": ("characters", (10, 678, 273, 940), 150),
    "portrait_shade": ("characters", (776, 678, 1041, 940), 150),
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
    "cobble": ("town", (438, 810, 476, 866)),
}


# Building interiors: plain crops at native size (scaled up in-game). Collision
# boxes in scripts/main.gd are given in these images' pixel coordinates, so
# changing a box here means updating them too.
INTERIORS = {
    "interior_house": ("town", (17, 380, 163, 563)),
    "interior_shop": ("town", (501, 350, 645, 564)),
    "interior_barn": ("town", (1246, 346, 1385, 561)),
    "interior_smithy": ("town", (655, 345, 805, 570)),
    "interior_stable": ("town", (1404, 352, 1523, 558)),
    "interior_cottage": ("town", (179, 364, 320, 560)),
    "interior_inn": ("town", (344, 341, 480, 559)),
    "interior_church": ("town", (817, 340, 940, 560)),
    "interior_mill": ("town", (964, 340, 1078, 550)),
    "interior_castle": ("town", (1100, 335, 1222, 556)),
}


# Action poses for using weapons/shields, from the "Character Weapon Mockups" on the
# weapons sheet (and one protagonist frame). Each: (sheet, box, erase, anchors).
# `erase` lists boxes (relative to `box`) whose pixels are cleared to remove the
# weapon drawn into the mockup; the game draws the equipped one in its place.
# `anchors` are points (relative to `box`) the game attaches items to: "hand"
# (weapon grip) and "shield" (shield centre). All poses use one scale so the
# character stays the same size as the walking sprites.
POSE_SCALE = 50 / 119
POSES = {
    # Side view, arm out (mockup: sword swing). Facing right.
    "pose_side_attack": ("weapons", (769, 734, 898, 854), [(66, 0, 129, 84)], {"hand": (63, 72)}),
    # Three-quarter front, sword forward (protagonist sheet). Used when facing down.
    "pose_down_attack": ("characters", (568, 267, 680, 368), [(70, 0, 112, 62)], {"hand": (66, 56)}),
    # Back view (mockup). Used when facing up, for attacking and blocking.
    "pose_up": ("weapons", (1145, 736, 1212, 854), [(0, 74, 11, 118)],
                {"hand": (13, 70), "shield": (54, 48)}),
    # Shield raised in front (mockup). Used for blocking down/left/right.
    "pose_block": ("weapons", (1036, 735, 1109, 851), [(0, 70, 11, 86)], {"hand": (12, 72), "shield": (53, 62)}),
    # Drawing the bow, side view (mockup). The bow is part of the pose.
    "pose_bow_side": ("weapons", (778, 865, 895, 986), [], {"hand": (95, 48)}),
}


# Farm sheets (art/source/farm_sheet_*.png) have a real alpha channel, so sprites
# are cut using it instead of a background colour.
# Crop growth stages, seed (index 0) to ripe (last); each stage sits on its own
# soil square and is drawn over a field tile.
CROP_STAGES = {
    "turnip": [(30, 824, 101, 885), (112, 823, 189, 885), (199, 815, 282, 884), (293, 802, 373, 884),
               (381, 799, 464, 885)],
    "carrot": [(943, 805, 1021, 878), (1033, 805, 1109, 878), (1119, 805, 1202, 878), (1208, 801, 1292, 878),
               (1308, 803, 1393, 880)],
    "potato": [(493, 824, 570, 885), (581, 822, 656, 885), (668, 813, 749, 885), (760, 799, 829, 883),
               (836, 801, 910, 885)],
    "strawberry": [(942, 900, 1018, 987), (1028, 898, 1109, 987), (1118, 897, 1203, 987), (1210, 899, 1290, 987)],
    "tomato": [(32, 905, 101, 986), (111, 904, 189, 986), (197, 895, 282, 987), (291, 895, 373, 987),
               (381, 892, 463, 986)],
    "cabbage": [(942, 900, 1018, 987), (1028, 898, 1109, 987), (1306, 900, 1382, 988), (1390, 900, 1457, 987),
                (1462, 903, 1526, 986)],
    "corn": [(484, 903, 566, 989), (575, 904, 654, 989), (664, 895, 742, 990), (750, 888, 827, 989),
             (837, 894, 916, 989)],
}
CROP_STAGE_SCALE = 0.43  # soil square (~75px) -> one 32px field tile
# Seed packet and harvested-produce icons per crop.
CROP_ICONS = {
    "turnip": ((963, 614, 1020, 691), (935, 705, 981, 786)),
    "carrot": ((1096, 614, 1155, 691), (1108, 707, 1184, 784)),
    "potato": ((1031, 614, 1085, 691), (1020, 725, 1078, 783)),
    "strawberry": ((1385, 614, 1442, 691), (1449, 706, 1520, 784)),
    "tomato": ((1168, 614, 1226, 691), (1211, 715, 1271, 781)),
    "cabbage": ((1454, 614, 1511, 691), (710, 712, 784, 787)),
    "corn": ((1239, 614, 1300, 691), (1284, 706, 1343, 786)),
}
# Other farm-sheet sprites: name -> (sheet, box, target height).
FARM_SPRITES = {
    "tool_hoe": ("c", (13, 610, 96, 682), 28),
    "tool_can": ("c", (120, 609, 203, 684), 24),
    "tool_axe": ("c", (213, 607, 307, 691), 28),
    "tool_scythe": ("b", (1468, 320, 1532, 372), 26),
    "tool_mallet": ("b", (1406, 389, 1458, 444), 28),
    # Fences: rail section's posts land on the tile edges so neighbours join up.
    "fence_rail": ("c", (396, 235, 516, 315), 27),
    "fence_post": ("c", (327, 235, 363, 315), 27),
    "gate_closed": ("c", (934, 240, 1056, 322), 28),
    "gate_open": ("c", (1070, 237, 1168, 324), 30),
    # Choppable trees: stump left after felling, sapling when one regrows.
    "stump": ("c", (105, 432, 196, 502), 22),
    "sapling": ("c", (1269, 414, 1375, 512), 34),
    "wood_icon": ("c", (985, 434, 1100, 505), 20),
    # Livestock and what they give; barn/stable fittings.
    "animal_chicken": ("a", (1412, 825, 1448, 866), 22),
    "animal_hen": ("a", (1495, 825, 1531, 866), 22),
    "animal_chick": ("a", (1417, 872, 1451, 913), 14),
    "animal_horse": ("a", (1420, 921, 1532, 1012), 48),
    "animal_cow": ("a", (1270, 826, 1339, 882), 32),
    # Breakable rocks (big -> medium -> small as the mallet breaks them) and stone walls.
    "rock_big": ("a", (1108, 40, 1165, 97), 26),
    "rock_mid": ("a", (1305, 40, 1355, 92), 21),
    "rock_small": ("a", (1478, 38, 1517, 87), 16),
    "wall_rail": ("a", (800, 185, 886, 241), 30),
    "wall_post": ("a", (912, 190, 973, 240), 30),
    "animal_cow_brown": ("a", (1346, 830, 1402, 882), 32),
    "item_egg": ("a", (797, 979, 828, 1018), 12),
    "item_milk": ("a", (844, 930, 886, 983), 18),
    "hay_bale": ("a", (486, 916, 556, 996), 22),
    "trough": ("a", (18, 900, 116, 952), 16),
    "nest_box": ("a", (250, 963, 311, 1016), 20),
}
# Field soil tiles, scaled to exactly one 32x32 tile.
FARM_TILES = {
    "soil_dry": ("c", (722, 8, 829, 114)),
    "soil_wet": ("c", (842, 8, 949, 114)),
}


def cut_alpha(img, box):
    """Crops a sprite using the sheet's alpha; drops the soft halo so edges stay crisp."""
    a = np.asarray(img.crop(box).convert("RGBA")).copy()
    alpha = a[:, :, 3]
    lab, n = ndimage.label(alpha > 100)
    if n > 1:  # keep the main sprite, drop bits of neighbours caught in the box
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        keep = [i + 1 for i, sz in enumerate(sizes) if sz >= max(sizes) * 0.05]
        alpha[~np.isin(lab, keep)] = 0
    a[:, :, 3] = np.where(alpha > 100, 255, 0)
    out = Image.fromarray(a, "RGBA")
    return out.crop(out.getbbox())


def write_farm_sprites():
    farm = {k: Image.open(f"{SRC}/farm_sheet_{k}.png") for k in ("a", "b", "c")}
    count = 0
    for crop, boxes in CROP_STAGES.items():
        for i, box in enumerate(boxes):
            spr = cut_alpha(farm["c"], box)
            size = (round(spr.width * CROP_STAGE_SCALE), round(spr.height * CROP_STAGE_SCALE))
            spr.resize(size, Image.LANCZOS).save(f"{OUT}/crop_{crop}_{i}.png")
            count += 1
    for crop, (packet, produce) in CROP_ICONS.items():
        for kind, box, height in (("seeds", packet, 30), ("produce", produce, 24)):
            spr = cut_alpha(farm["c"], box)
            w = round(spr.width * height / spr.height)
            spr.resize((w, height), Image.LANCZOS).save(f"{OUT}/{kind}_{crop}.png")
            count += 1
    for name, (sheet, box, height) in FARM_SPRITES.items():
        spr = cut_alpha(farm[sheet], box)
        w = round(spr.width * height / spr.height)
        spr.resize((w, height), Image.LANCZOS).save(f"{OUT}/{name}.png")
        count += 1
    for name, (sheet, box) in FARM_TILES.items():
        farm[sheet].crop(box).convert("RGB").resize((32, 32), Image.LANCZOS).save(f"{OUT}/{name}.png")
        count += 1
    return count


def bg_color(a):
    dark = a[a.sum(2) < 150]
    return np.median(dark.reshape(-1, 3), axis=0)


def cut(img, box, bg, tol=48, erase=(), with_origin=False, holes=0):
    a = np.asarray(img.crop(box).convert("RGB")).astype(int)
    near = np.abs(a - bg).sum(2) < tol
    lab, _ = ndimage.label(near)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    background = np.isin(lab, list(border))
    # Optionally also clear enclosed background pockets (e.g. between bow and string).
    if holes:
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, lab.max() + 1))
        big = [i + 1 for i, sz in enumerate(sizes) if sz >= holes]
        background |= np.isin(lab, big)
    # Drop small specks that are disconnected from the main sprite.
    fg_lab, n = ndimage.label(~background)
    if n > 1:
        sizes = ndimage.sum(np.ones_like(fg_lab), fg_lab, range(1, n + 1))
        keep = [i + 1 for i, s in enumerate(sizes) if s >= max(sizes) * 0.04]
        background |= ~np.isin(fg_lab, keep)
    for x0, y0, x1, y1 in erase:
        background[y0:y1, x0:x1] = True
    rgba = np.dstack([a, np.where(background, 0, 255)]).astype(np.uint8)
    out = Image.fromarray(rgba, "RGBA")
    bbox = out.getbbox()
    if with_origin:
        return out.crop(bbox), bbox[:2]
    return out.crop(bbox)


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
    write_poses(sheets, bgs)
    n_farm = write_farm_sprites() + write_placeholders()
    print(f"wrote {len(SPRITES) + len(TEXTURES) + len(INTERIORS) + len(POSES) + n_farm} images to {OUT}/")


def write_poses(sheets, bgs):
    """Cuts the action poses and writes their anchors to scripts/pose_data.gd."""
    lines = [
        "## Generated by tools/slice_sprites.py: do not edit by hand.",
        "## Action poses: size and attachment points (pixels, in the sprite image).",
        "const POSES := {",
    ]
    for name, (sheet, box, erase, anchors) in POSES.items():
        spr, origin = cut(sheets[sheet], box, bgs[sheet], TOLERANCE[sheet], erase=erase, with_origin=True,
                          holes=40 if name == "pose_bow_side" else 0)
        w = max(1, round(spr.width * POSE_SCALE))
        h = max(1, round(spr.height * POSE_SCALE))
        spr.resize((w, h), Image.LANCZOS).save(f"{OUT}/{name}.png")
        pts = ", ".join(
            f'"{k}": Vector2({(x - origin[0]) * POSE_SCALE:.1f}, {(y - origin[1]) * POSE_SCALE:.1f})'
            for k, (x, y) in anchors.items())
        lines.append(f'\t"{name}": {{"size": Vector2({w}, {h}), {pts}}},')
    lines.append("}")
    with open("scripts/pose_data.gd", "w") as f:
        f.write("\n".join(lines) + "\n")


def write_placeholders():
    """Stand-in art drawn here until the real sprites arrive."""
    from PIL import ImageDraw
    # Stone icon for the HUD: a couple of grey stones.
    img = Image.new("RGBA", (20, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((1, 4, 12, 15), fill=(130, 130, 140, 255), outline=(45, 45, 55, 255))
    d.ellipse((8, 1, 19, 12), fill=(160, 160, 170, 255), outline=(45, 45, 55, 255))
    img.save(f"{OUT}/stone_icon.png")
    return 1


if __name__ == "__main__":
    main()
