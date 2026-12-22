#!/usr/bin/env python3
"""Builds the town from the concept painting (art/source/town_concept.png).

The painting itself is the town's ground. This script is where every town
coordinate lives. All shapes below are in the painting's pixels (1536 x 840
map area); the game draws it SCALE times larger.

Outputs:
  assets/maps/town_map.png        the painting, scaled up (the town's ground)
  assets/maps/town_walk.png       walkability: one pixel per CELL x CELL painting
                                  pixels, white = walkable, black = blocked. The
                                  game builds the town's walls and the townsfolk's
                                  paths from it. Edit WALK / BLOCK below (or the
                                  PNG itself) to change where you can go.
  assets/sprites/townmap_*.png    cut-outs of the buildings bandits can wreck (so
                                  they can be shown wrecked) and of tree canopies
                                  you walk behind on the hidden paths
  assets/sprites/chest.png        the treasure chest, from the asset strip
  scripts/town_layout.gd          the same coordinates for the game (generated)

Run: python3 tools/build_town.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art/source/town_concept.png"
MAP_H = 840          # the painting's map area (the asset strip is below)
SCALE = 1.5          # game pixels per painting pixel
CELL = 8             # painting pixels per walkability cell

# --- Where you can walk ------------------------------------------------------
# Everything starts blocked. WALK opens areas, then BLOCK closes things inside
# them. ("rect", x0, y0, x1, y1) or ("ellipse", cx, cy, rx, ry).
WALK = [
    # West entry from the farm road, the blue cottage's yard, and on to the square.
    ("rect", 0, 500, 250, 528), ("rect", 240, 500, 305, 530),
    # The square: inn, shop, chapel and forge along the top, the fountain in the middle.
    ("rect", 300, 376, 1170, 598), ("rect", 1160, 436, 1290, 600),
    # Square to the castle stairs, past the lamp by the forge.
    ("rect", 1160, 400, 1200, 440),
    ("rect", 812, 376, 845, 392), ("rect", 1040, 376, 1080, 400),
    # Up the west steps to Lila's garden path and the old shrine.
    ("rect", 255, 280, 345, 380), ("rect", 215, 222, 330, 285), ("rect", 200, 130, 285, 225),
    ("rect", 160, 105, 315, 140),
    # Down the big steps to the stone bridge and the docks.
    ("rect", 785, 590, 880, 712), ("rect", 770, 708, 945, 745), ("rect", 940, 708, 1080, 795),
    ("rect", 950, 790, 1250, 828),
    # The lane under the square's fence, the small steps, and the lower meadow.
    ("rect", 545, 640, 790, 668), ("rect", 618, 660, 685, 775), ("rect", 545, 765, 775, 805),
    ("rect", 745, 735, 790, 772),
    # The park along the bottom: shrine, blossom trees, the old column.
    ("rect", 0, 795, 600, 838),
    # East: the steps up to the castle, the castle yard, the hilltop farm and the windmill.
    ("rect", 1190, 238, 1260, 440), ("rect", 1150, 200, 1262, 240), ("rect", 1075, 205, 1160, 238),
    ("rect", 1000, 150, 1078, 235), ("rect", 848, 182, 1005, 226), ("rect", 848, 160, 875, 200),
    ("rect", 960, 160, 1000, 200), ("rect", 1255, 222, 1460, 246),
    # West of the windmill, over the wooden bridge, to the nook below the cliff stairs.
    ("rect", 770, 135, 860, 172), ("rect", 700, 112, 790, 160), ("rect", 575, 112, 710, 150),
    ("rect", 455, 108, 580, 150),
    # The east farmhouse and its yard.
    ("rect", 1255, 415, 1305, 480), ("rect", 1255, 474, 1505, 512),
    # Hidden: behind the big oak and the blue cottage.
    ("rect", 8, 330, 48, 505), ("rect", 40, 352, 250, 378),
    # Hidden: behind the pine by the column.
    ("rect", 500, 700, 560, 800),
]
BLOCK = [
    # Buildings.
    ("rect", 385, 165, 560, 372), ("rect", 558, 220, 698, 384), ("rect", 758, 232, 908, 385), ("rect", 805, 146, 848, 232),
    ("rect", 948, 240, 1122, 394), ("rect", 92, 375, 258, 500), ("rect", 1035, 445, 1172, 588),
    ("rect", 1125, 0, 1262, 202), ("rect", 1255, 40, 1510, 222), ("rect", 1290, 318, 1508, 474),
    ("rect", 1075, 628, 1240, 792), ("rect", 868, 0, 962, 182),
    # Around the square.
    ("rect", 444, 386, 514, 424), ("rect", 390, 425, 418, 500), ("rect", 424, 430, 509, 535),
    ("rect", 514, 471, 569, 501), ("rect", 509, 396, 569, 446), ("rect", 340, 505, 452, 598),
    ("rect", 493, 505, 597, 598), ("rect", 612, 538, 646, 565), ("rect", 644, 406, 734, 451),
    ("rect", 660, 515, 690, 562), ("ellipse", 803, 478, 102, 62), ("rect", 858, 396, 943, 446),
    ("rect", 1008, 411, 1078, 446), ("rect", 1038, 446, 1058, 491), ("rect", 1170, 496, 1265, 565),
    ("rect", 1000, 562, 1040, 598),
    # The docks and the well.
    ("rect", 955, 735, 995, 772), ("rect", 1045, 735, 1085, 772), ("rect", 1078, 140, 1128, 200),
    # The shrine: statues, the portal, its lamps.
    ("rect", 120, 20, 170, 125), ("rect", 310, 20, 362, 125), ("rect", 190, 0, 285, 112),
    ("rect", 170, 85, 190, 122), ("rect", 293, 85, 312, 122),
    # Tree trunks, the park shrine and the column.
    ("rect", 462, 780, 492, 800), ("rect", 70, 790, 115, 805), ("rect", 150, 712, 238, 802),
    ("rect", 255, 760, 292, 802), ("rect", 343, 760, 378, 798), ("rect", 405, 648, 462, 802),
]

# --- Buildings bandits can wreck --------------------------------------------
# kind: outline (cut out so it can be darkened when wrecked) and door.
BUILDINGS = {
    "inn": {"outline": [(388, 372), (388, 185), (440, 180), (445, 155), (478, 155), (480, 180),
                        (552, 182), (556, 372)], "door": (471, 376)},
    "church": {"outline": [(760, 388), (760, 300), (812, 232), (812, 165), (830, 146), (850, 165),
                           (850, 232), (905, 300), (905, 388)], "door": (828, 392)},
    "windmill": {"outline": [(872, 194), (868, 110), (848, 30), (890, 0), (968, 0), (1005, 40),
                             (966, 110), (962, 194)], "door": (918, 196)},
    "cottage_west": {"outline": [(96, 502), (96, 445), (128, 396), (150, 376), (205, 378), (260, 445),
                                 (260, 502)], "door": (185, 504)},
    "cottage_east": {"outline": [(1033, 592), (1033, 520), (1098, 444), (1132, 452), (1174, 520),
                                 (1174, 592)], "door": (1105, 594)},
    "farmhouse_east": {"outline": [(1292, 478), (1292, 410), (1349, 316), (1405, 370), (1405, 338),
                                   (1506, 338), (1506, 478)], "door": (1350, 480)},
    "farmhouse_hill": {"outline": [(1256, 228), (1256, 140), (1327, 42), (1398, 140), (1398, 148),
                                   (1506, 148), (1506, 228)], "door": (1330, 230)},
}
# Doors that are always open (the shops and the castle).
DOORS = {"shop": (631, 388), "smithy": (1060, 400), "castle": (1185, 206)}

# --- Other places ------------------------------------------------------------
ENTRY = (24, 514)             # where you arrive from the farm (west edge)
STALLS = {                    # market stalls: centre of the stall, where the seller stands
    "builder": {"center": (396, 552), "seller": (396, 500)},
    "market": {"center": (545, 552), "seller": (545, 500)},
}
CHESTS = {                    # hidden treasure, one each
    "oak": (226, 364), "pine": (535, 728), "bridge": (470, 124),
}
CANOPIES = {                  # canopies you walk behind: (box x0, y0, x1, y1, trunk base y)
    "oak": (14, 292, 160, 452, 446), "pine": (440, 618, 520, 800, 798),
}
RAID_SPAWNS = [(30, 514), (1000, 780), (300, 815), (1400, 232), (1400, 495)]
SHRINE = (237, 118)           # in front of the portal
# Where you can fish: the painted water inside these boxes (x0, y0, x1, y1).
FISHING = {"river": (565, 150, 735, 250), "sea": (770, 705, 1536, 840)}
CHEST_SRC = (1492, 857, 1527, 895)


def shape_box(s):
    if s[0] == "rect":
        return s[1:5]
    _, cx, cy, rx, ry = s
    return (cx - rx, cy - ry, cx + rx, cy + ry)


def build_mask(w, h):
    mask = Image.new("L", (w * CELL, h * CELL), 0)
    d = ImageDraw.Draw(mask)
    for shapes, value in ((WALK, 255), (BLOCK, 0)):
        for s in shapes:
            x0, y0, x1, y1 = shape_box(s)
            if s[0] == "rect":
                d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=value)
            else:
                d.ellipse([x0, y0, x1, y1], fill=value)
    # A cell is walkable only if all of it is (so walls never cut corners).
    small = mask.resize((w, h), Image.BOX)
    return small.point(lambda v: 255 if v >= 250 else 0)


def cutout(big, polygon, name):
    pts = [(x * SCALE, y * SCALE) for x, y in polygon]
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    box = (int(min(xs)), int(min(ys)), int(max(xs)) + 1, int(max(ys)) + 1)
    alpha = Image.new("L", big.size, 0)
    ImageDraw.Draw(alpha).polygon(pts, fill=255)
    out = big.convert("RGBA")
    out.putalpha(alpha)
    out.crop(box).save(ROOT / f"assets/sprites/{name}.png")
    return box


def ellipse_cutout(big, box, name):
    b = [int(v * SCALE) for v in box]
    alpha = Image.new("L", big.size, 0)
    ImageDraw.Draw(alpha).ellipse(b, fill=255)
    out = big.convert("RGBA")
    out.putalpha(alpha)
    out.crop((b[0], b[1], b[2] + 1, b[3] + 1)).save(ROOT / f"assets/sprites/{name}.png")
    return b


def chest(src):
    c = src.crop(CHEST_SRC).convert("RGBA")
    px = c.load()
    for y in range(c.height):
        for x in range(c.width):
            r, g, b, _ = px[x, y]
            if b > r + 18 and b > g and r < 60:
                px[x, y] = (0, 0, 0, 0)
    c = c.resize((round(c.width * SCALE * 0.8), round(c.height * SCALE * 0.8)), Image.LANCZOS)
    c.save(ROOT / "assets/sprites/chest.png")


def v(p):
    return "Vector2(%g, %g)" % (round(p[0] * SCALE, 1), round(p[1] * SCALE, 1))


def main():
    src = Image.open(SRC).convert("RGB")
    painting = src.crop((0, 0, src.width, MAP_H))
    size = (round(painting.width * SCALE), round(painting.height * SCALE))
    big = painting.resize(size, Image.LANCZOS)
    (ROOT / "assets/maps").mkdir(parents=True, exist_ok=True)
    big.save(ROOT / "assets/maps/town_map.png")
    w, h = painting.width // CELL, MAP_H // CELL
    build_mask(w, h).save(ROOT / "assets/maps/town_walk.png")
    chest(src)

    lines = [
        "extends RefCounted",
        "## The town's layout, generated by tools/build_town.py from the concept",
        "## painting: edit the script and run it again, don't edit this file.",
        "## Positions are game pixels from the town's top-left corner.",
        "",
        "const SIZE := %s" % "Vector2(%d, %d)" % size,
        "## Game pixels per walkability cell (one pixel of town_walk.png).",
        "const CELL := %g" % (CELL * SCALE),
        "const ENTRY := %s" % v(ENTRY),
        "const SHRINE := %s" % v(SHRINE),
    ]
    blds = []
    for kind, b in BUILDINGS.items():
        box = cutout(big, b["outline"], "townmap_" + kind)
        base = ((box[0] + box[2]) / 2 / SCALE, box[3] / SCALE)
        blds.append('\t"%s": {"base": %s, "door": %s, "size": Vector2(%d, %d)},' % (
            kind, v(base), v(b["door"]), box[2] - box[0], box[3] - box[1]))
    lines += ["## Buildings bandits can wreck: bottom-centre of their cut-out, and door.",
              "const BUILDINGS := {"] + blds + ["}"]
    lines += ["## Doors that are always open.", "const DOORS := {"]
    lines += ['\t"%s": %s,' % (k, v(p)) for k, p in DOORS.items()] + ["}"]
    lines += ["## Market stalls: the stall's centre and where its seller stands.", "const STALLS := {"]
    lines += ['\t"%s": {"center": %s, "seller": %s},' % (k, v(s["center"]), v(s["seller"]))
              for k, s in STALLS.items()] + ["}"]
    lines += ["## Where you can fish: the painted water inside these boxes.", "const FISHING := {"]
    lines += ['\t"%s": Rect2(%s, %s),' % (k, v((b[0], b[1]))[8:-1], v((b[2] - b[0], b[3] - b[1]))[8:-1])
              for k, b in FISHING.items()] + ["}"]
    lines += ["## Hidden treasure chests.", "const CHESTS := {"]
    lines += ['\t"%s": %s,' % (k, v(p)) for k, p in CHESTS.items()] + ["}"]
    cans = []
    for k, c in CANOPIES.items():
        b = ellipse_cutout(big, c[:4], "townmap_canopy_" + k)
        cans.append('\t"%s": {"center_x": %g, "top": %g, "base_y": %s},' % (
            k, (b[0] + b[2]) / 2, b[1], round(c[4] * SCALE, 1)))
    lines += ["## Tree canopies drawn over you on the hidden paths (sprite townmap_canopy_<id>).",
              "const CANOPIES := {"] + cans + ["}"]
    lines += ["## Where bandits come into town.", "const RAID_SPAWNS := ["]
    lines += ["\t%s," % v(p) for p in RAID_SPAWNS] + ["]", ""]
    (ROOT / "scripts/town_layout.gd").write_text("\n".join(lines))
    print("town map", size, "walk grid", (w, h))


if __name__ == "__main__":
    main()
