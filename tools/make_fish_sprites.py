#!/usr/bin/env python3
"""Placeholder art for fishing, until there's a fish sheet.

Writes:
  assets/sprites/fish_<id>.png   a small side-on fish for each kind in FISH
  assets/sprites/tool_rod.png    the hotbar icon: the rod cut from the farmer's
                                 own fishing frame (run slice_player.py first)

Run: python3 tools/make_fish_sprites.py   (needs Pillow and NumPy)
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/sprites"

# id: (body colour, belly colour, fin colour, length, height)
FISH = {
    "bluegill": ((70, 110, 170), (230, 170, 80), (50, 80, 130), 14, 9),
    "carp": ((150, 120, 60), (220, 200, 140), (120, 90, 40), 17, 8),
    "catfish": ((90, 85, 80), (190, 180, 160), (60, 55, 50), 19, 7),
    "perch": ((140, 160, 60), (240, 220, 150), (210, 90, 40), 14, 8),
    "trout": ((120, 140, 120), (240, 180, 180), (90, 110, 90), 17, 7),
    "salmon": ((200, 110, 90), (250, 200, 180), (160, 70, 60), 19, 8),
    "sardine": ((150, 175, 200), (235, 240, 245), (110, 130, 160), 12, 5),
    "sea_bass": ((90, 100, 120), (220, 225, 230), (60, 70, 90), 17, 8),
    "squid": ((230, 200, 210), (250, 235, 240), (200, 150, 170), 14, 7),
    "golden_koi": ((245, 180, 40), (255, 235, 150), (230, 110, 30), 17, 8),
}


def fish(body, belly, fin, length, height):
    w, h = length + 7, height + 4
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    top, bot = 2, 2 + height - 1
    # Tail, then body, then a belly stripe, then fins and an eye; dark outline.
    d.polygon([(1, top), (6, (top + bot) // 2), (1, bot)], fill=fin)
    d.ellipse([4, top, 4 + length, bot], fill=body)
    d.ellipse([7, (top + bot) // 2, 2 + length, bot], fill=belly)
    d.polygon([(8, top + 1), (11, top - 1), (14, top + 1)], fill=fin)
    ex, ey = 4 + length - 4, top + height // 3
    d.point((ex, ey), fill=(20, 20, 30))
    a = np.asarray(im).copy()
    solid = a[..., 3] > 0
    edge = np.zeros_like(solid)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        edge |= np.roll(np.roll(solid, dy, 0), dx, 1)
    edge &= ~solid
    a[edge] = (30, 30, 40, 255)
    return Image.fromarray(a)


def squid(body, belly, fin, length, height):
    w, h = length + 4, height + 6
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(length + 2, h // 2), (length - 4, 1), (5, 2), (5, h - 3), (length - 4, h - 2)], fill=body)
    for i in range(4):
        y = 3 + i * (h - 6) // 3
        d.line([(5, y), (1, y + (1 if i % 2 else -1))], fill=fin)
    d.point((8, h // 2 - 1), fill=(20, 20, 30))
    d.point((8, h // 2 + 1), fill=(20, 20, 30))
    return im


def rod_icon():
    """The rod, cut from the farmer's casting frame (everything right of his hands)."""
    frame = Image.open(OUT / "player/fish_0.png").convert("RGBA")
    a = np.asarray(frame).copy()
    a[:, :34] = 0
    box = Image.fromarray(a).getbbox()
    return Image.fromarray(a).crop(box)


def main():
    for k, v in FISH.items():
        (squid if k == "squid" else fish)(*v).save(OUT / f"fish_{k}.png")
    rod_icon().save(OUT / "tool_rod.png")
    print(f"wrote {len(FISH)} fish and the rod icon")


if __name__ == "__main__":
    main()
