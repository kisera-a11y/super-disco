"""Draws placeholder battle sprites for the wild foes (until there's real art).

Writes assets/sprites/foes/<id>.png: small pixel-art creatures, facing you.
Run: python3 tools/make_foe_sprites.py
"""
import math
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "foes")
OUTLINE = (24, 18, 28, 255)


def blank(w, h):
    return [[None] * w for _ in range(h)]


def put(px, x, y, c):
    if 0 <= y < len(px) and 0 <= x < len(px[0]):
        px[y][x] = c


def ellipse(px, cx, cy, rx, ry, c, shade=None):
    for y in range(len(px)):
        for x in range(len(px[0])):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d <= 1.0:
                col = c
                # Darker towards the bottom right, lighter at the top left.
                if shade and (x - cx) / rx + (y - cy) / ry > 0.7:
                    col = shade[0]
                elif shade and (x - cx) / rx + (y - cy) / ry < -0.9:
                    col = shade[1]
                put(px, x, y, col)


def eye(px, x, y, iris=(30, 20, 30, 255)):
    for dx, dy in [(0, 0), (1, 0), (0, 1), (1, 1)]:
        put(px, x + dx, y + dy, (250, 250, 240, 255))
    put(px, x + 1, y + 1, iris)
    put(px, x, y + 1, iris)


def outline(px):
    h, w = len(px), len(px[0])
    out = [row[:] for row in px]
    for y in range(h):
        for x in range(w):
            if px[y][x] is None:
                for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
                    if 0 <= x + dx < w and 0 <= y + dy < h and px[y + dy][x + dx] not in (None, OUTLINE):
                        out[y][x] = OUTLINE
                        break
    return out


def save(px, name):
    px = outline(px)
    h, w = len(px), len(px[0])
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(h):
        for x in range(w):
            if px[y][x]:
                im.putpixel((x, y), px[y][x])
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, name + ".png"))


def thornling():
    px = blank(30, 30)
    green, dark, light = (86, 160, 70, 255), (50, 105, 48, 255), (140, 205, 100, 255)
    # Spikes all round.
    for i in range(10):
        a = i * math.tau / 10 + 0.3
        for r in range(9, 14):
            put(px, int(15 + math.cos(a) * r), int(17 + math.sin(a) * r * 0.9), (120, 90, 50, 255) if r > 11 else dark)
    ellipse(px, 15, 17, 10, 9, green, (dark, light))
    # Leaf sprout on top.
    for y in range(3, 8):
        put(px, 15, y, dark)
    ellipse(px, 18, 4, 3, 1.6, light)
    eye(px, 10, 14)
    eye(px, 18, 14)
    for x in range(12, 19):
        put(px, x, 21 + (1 if x in (12, 18) else 0), (40, 30, 30, 255))
    return px


def mudling():
    px = blank(34, 28)
    mud, dark, light = (128, 92, 58, 255), (90, 62, 40, 255), (170, 130, 88, 255)
    ellipse(px, 17, 17, 15, 11, mud, (dark, light))
    # Flat bottom and drips.
    for y in range(24, 28):
        for x in range(34):
            px[y][x] = None
    for x in range(4, 31):
        put(px, x, 24, dark)
    for x, n in [(8, 3), (15, 2), (24, 3)]:
        for y in range(24, 24 + n):
            put(px, x, y, dark)
    # Lumps on top.
    ellipse(px, 12, 8, 4, 3, mud, (dark, light))
    ellipse(px, 22, 9, 3, 2.5, mud, (dark, light))
    eye(px, 11, 14, (200, 60, 40, 255))
    eye(px, 21, 14, (200, 60, 40, 255))
    for x in range(13, 22):
        put(px, x, 20, (60, 40, 26, 255))
    return px


def dusk_crow():
    px = blank(36, 30)
    body, dark, light = (70, 56, 96, 255), (42, 34, 62, 255), (110, 92, 140, 255)
    # Wings spread out to the sides.
    for side in (-1, 1):
        for i in range(12):
            top = 10 + i // 2
            for y in range(top, top + 8 - i // 3):
                put(px, 18 + side * (6 + i), y, dark if (y - top) % 3 == 2 else body)
    ellipse(px, 18, 15, 7, 9, body, (dark, light))
    ellipse(px, 18, 8, 5, 4.5, body, (dark, light))
    eye(px, 15, 7, (220, 40, 40, 255))
    eye(px, 19, 7, (220, 40, 40, 255))
    # Beak.
    for y, (a, b) in enumerate([(16, 20), (17, 19), (18, 18)]):
        for x in range(a, b + 1):
            put(px, x, 10 + y, (230, 180, 60, 255))
    # Feet.
    for x in (15, 21):
        for y in range(24, 28):
            put(px, x, y, (230, 180, 60, 255))
        put(px, x - 1, 27, (230, 180, 60, 255))
        put(px, x + 1, 27, (230, 180, 60, 255))
    return px


if __name__ == "__main__":
    save(thornling(), "thornling")
    save(mudling(), "mudling")
    save(dusk_crow(), "dusk_crow")
    print("wrote", sorted(os.listdir(OUT)))
