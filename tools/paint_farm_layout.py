"""Paints the starting farm's layout (60 x 40 tiles of 32 px) from simple
shapes, following the approved concept (art/source/farm_concept.png), and
prints it as the MAP text in scripts/farm_layout.gd.

The layout in farm_layout.gd is the real data: this script is only a quick
way to redraw it from shapes. Run: python3 tools/paint_farm_layout.py
"""
import math

W, H = 60, 40
g = [["." for _ in range(W)] for _ in range(H)]


def rect(x0, y0, x1, y1, ch):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 <= x < W and 0 <= y < H:
                g[y][x] = ch


def ellipse(cx, cy, rx, ry, ch, wobble=0.0):
    for y in range(H):
        for x in range(W):
            a = math.atan2(y - cy, x - cx)
            r = 1 + wobble * math.sin(a * 3 + 1.3) + wobble * 0.5 * math.cos(a * 5)
            if ((x - cx) / (rx * r)) ** 2 + ((y - cy) / (ry * r)) ** 2 <= 1:
                g[y][x] = ch


def cells(points, ch):
    for x, y in points:
        g[y][x] = ch


# ---- forest all round (irregular) ----
rect(0, 0, W - 1, 1, "~")
rect(0, 38, W - 1, 39, "~")
rect(0, 0, 0, H - 1, "~")
rect(59, 0, 59, H - 1, "~")
for x0, y0, x1, y1 in [(1, 2, 3, 3), (56, 2, 58, 3), (57, 4, 58, 8), (57, 9, 58, 14), (58, 15, 58, 30),
                       (1, 33, 4, 37), (5, 37, 7, 37), (55, 36, 58, 37), (57, 31, 58, 35), (22, 37, 28, 37),
                       (36, 37, 44, 37), (1, 26, 2, 32), (46, 37, 50, 37)]:
    rect(x0, y0, x1, y1, "~")

# ---- north: the upper ridge and the orchard terrace (level 2) ----
rect(1, 2, 55, 3, ",")
rect(1, 2, 4, 3, "~")
rect(42, 2, 56, 8, ",")
rect(1, 4, 40, 5, "#")          # ridge cliff (two tiles high)
rect(41, 4, 41, 8, "#")         # orchard terrace, west side
rect(41, 9, 57, 10, "#")        # orchard terrace, south face
rect(30, 0, 33, 3, "c")         # the road in from town, under the arch
rect(30, 4, 33, 5, "s")         # stairs down the ridge
rect(48, 9, 49, 10, "s")        # stairs up to the orchard

# ---- level 1 drops to the south meadow along row 26 ----
rect(3, 26, 57, 27, "#")
rect(30, 26, 33, 27, "s")       # main stairs
rect(13, 26, 14, 27, "s")       # stairs down to the pond

# ---- stream from the north, waterfalls where it crosses the cliffs ----
rect(5, 0, 6, 25, "r")
rect(5, 4, 6, 5, "F")
rect(5, 26, 6, 27, "F")
rect(5, 28, 6, 30, "r")
rect(1, 4, 4, 5, "#")
rect(3, 26, 4, 27, "#")
rect(1, 6, 4, 25, ",")          # the west bank (space for a mill)
rect(5, 12, 6, 12, "b")         # footbridge

# ---- the pond in the south-west, with a dock ----
ellipse(14.5, 32, 8.5, 4.6, "w", wobble=0.12)
rect(6, 30, 8, 31, "w")         # where the stream flows in
rect(13, 28, 14, 30, "b")       # dock out into the pond
cells([(7, 28), (8, 28), (9, 28), (7, 29), (8, 29)], "w")  # where the stream runs into the pond

# ---- roads ----
rect(31, 6, 32, 25, "c")        # main road north-south
rect(31, 28, 32, 39, "d")       # dirt trail south to the wilds
rect(30, 38, 33, 39, "d")
rect(15, 12, 30, 13, "c")       # to the farmhouse
rect(7, 12, 14, 12, "d")        # to the footbridge
rect(33, 12, 50, 13, "d")       # east to the barn and stable
rect(48, 11, 49, 11, "d")       # up to the orchard stairs
rect(13, 13, 14, 25, "d")       # down past the fields to the pond stairs

# ---- the ruins: a raised ledge in the south-east ----
rect(49, 28, 57, 33, ",")
rect(49, 28, 49, 33, "#")
rect(49, 34, 57, 35, "#")
rect(52, 34, 53, 35, "s")
rect(51, 29, 55, 32, "c")

# ---- trees to chop (t) and rocks to break (o) ----
cells([(9, 6), (12, 7), (27, 6), (27, 8), (36, 6), (38, 8), (8, 9), (2, 8), (3, 15), (2, 21),
       (37, 17), (39, 22), (28, 23), (9, 23), (36, 29), (44, 30), (40, 34), (46, 33), (34, 35),
       (24, 29), (26, 34), (20, 37), (45, 28), (57, 24), (47, 24), (52, 17), (56, 11)], "t")
cells([(10, 15), (26, 16), (35, 19), (38, 31), (42, 32), (44, 35), (37, 33), (29, 30), (25, 31),
       (55, 24), (44, 6), (53, 7), (2, 18)], "o")
# The overgrown south-east: a thicket of young woods and stones to clear.
cells([(35, 29), (37, 29), (40, 28), (42, 29), (34, 31), (36, 31), (39, 31), (41, 31), (43, 30), (47, 30),
       (35, 33), (38, 33), (40, 33), (43, 32), (45, 33), (47, 32), (36, 35), (39, 35), (41, 35), (43, 35),
       (46, 35), (34, 36), (38, 36), (42, 36), (45, 34), (48, 34), (44, 28), (47, 28)], "t")
cells([(37, 30), (40, 30), (38, 32), (42, 33), (44, 31), (46, 32), (37, 34), (40, 36)], "o")

if __name__ == "__main__":
    for row in g:
        print('\t"' + "".join(row) + '",')
