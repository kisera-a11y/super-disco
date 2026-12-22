"""Makes iron and gold copies of the farmer's tool frames, so an upgraded
tool shows in his hands while he swings it.

The character sheet draws each tool's head in grey metal. This repaints the
metal of the tool (and only the tool: other grey bits, like highlights on his
face, are left alone) in iron blue or gold, keeping its light and shade.

Writes assets/sprites/player/<frame>_iron.png and <frame>_gold.png.

It also repaints the Blue Buckler drawn on the front-view shield frames in the
other shields' colours: <frame>_kite.png, <frame>_knight.png, <frame>_warden.png.
tools/slice_player.py runs this after cutting the frames; it can also be run
on its own: python3 tools/tool_frames.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
PLAYER = ROOT / "assets/sprites/player"

# Where each frame's tool is: grey patches starting at or right/below of
# (x, y) are the tool. Watering-can frames are mostly splash; the can shows
# only in water_3 and water_4.
TOOL_AREAS = {
    "hoe_0": (24, 0), "hoe_1": (38, 0), "hoe_3": (30, 0),
    "water_3": (20, 0), "water_4": (20, 15),
    "axe_0": (28, 0), "axe_1": (22, 38), "axe_3": (40, 0),
    "scythe_0": (32, 0), "scythe_1": (30, 0), "scythe_3": (26, 0),
    "hammer_0": (34, 0), "hammer_1": (40, 0),
    # Front-view hoe: (x0, y0, x1, y1) boxes, as the head moves all round him
    # (and the swoosh, also pale, must be left alone).
    "front_hoe_5": (0, 18, 9, 34), "front_hoe_7": (5, 0, 22, 7), "front_hoe_9": (0, 0, 14, 12),
    "front_hoe_10": (5, 35, 20, 47), "front_hoe_11": (5, 39, 20, 50), "front_hoe_12": (8, 42, 20, 49),
}
# The front-view shield frames, and each shield's face colour (shadow, light).
SHIELD_FRAMES = [f"front_shield_{i}" for i in range(16)]
SHIELD_FACES = {"kite": ((95, 18, 22), (235, 80, 66)), "knight": ((66, 72, 84), (214, 220, 230)),
                "warden": ((22, 82, 40), (120, 214, 112))}
# Metal colours: (shadow, highlight).
METALS = {"iron": ((60, 80, 120), (190, 215, 245)), "gold": ((150, 90, 20), (255, 224, 100))}


def tool_mask(a, area):
    rgb = a[..., :3].astype(float)
    grey = (a[..., 3] > 0) & ((rgb.max(2) - rgb.min(2)) < 42) & (rgb.max(2) > 95)
    labels, _ = ndimage.label(grey)
    keep = np.zeros_like(grey)
    for i, sl in enumerate(ndimage.find_objects(labels), 1):
        part = labels[sl] == i
        if len(area) == 4:
            inside = sl[1].start >= area[0] and sl[0].start >= area[1] and sl[1].stop <= area[2] and sl[0].stop <= area[3]
            if part.sum() >= 3 and inside:
                keep[sl] |= part
        elif part.sum() >= 6 and sl[1].start >= area[0] and sl[0].start >= area[1]:
            keep[sl] |= part
    return keep


def recolour(a, mask, tier):
    out = a.copy()
    rgb = a[..., :3].astype(float)
    lo, hi = (np.array(c, float) for c in METALS[tier])
    tone = lo + (hi - lo) * np.clip(rgb.mean(2) / 255.0 * 1.3 - 0.2, 0, 1)[..., None]
    rgb[mask] = tone[mask]
    out[..., :3] = rgb.clip(0, 255).astype(np.uint8)
    return out


def shield_face(a):
    """The blue of the shield's face: blue inside its gold rim."""
    r, g, b = (a[..., c].astype(int) for c in range(3))
    solid = a[..., 3] > 0
    gold = solid & (r > 150) & (g > 100) & (b < 100) & (r - b > 80)
    # His hair is gold-ish too: the shield's rim and cross are the biggest
    # cluster of gold below his head.
    gold[: int(a.shape[0] * 0.3)] = False
    labels, n = ndimage.label(ndimage.binary_dilation(gold, iterations=2))
    if n == 0:
        return np.zeros_like(gold)
    sizes = ndimage.sum(gold, labels, range(1, n + 1))
    rim = gold & (labels == 1 + int(np.argmax(sizes)))
    # Inside the rim: between its leftmost and rightmost gold on each row, and
    # its top and bottom gold in each column (the rim has gaps at this size).
    inside = np.zeros_like(rim)
    for y in np.where(rim.any(1))[0]:
        xs = np.where(rim[y])[0]
        inside[y, xs[0]:xs[-1] + 1] = True
    cols = np.zeros_like(rim)
    for x in np.where(rim.any(0))[0]:
        ys = np.where(rim[:, x])[0]
        cols[ys[0]:ys[-1] + 1, x] = True
    blue = solid & (b > r + 25) & (b > g + 10)
    return inside & cols & blue


def repaint(a, mask, colours):
    out = a.copy()
    rgb = a[..., :3].astype(float)
    lo, hi = (np.array(c, float) for c in colours)
    tone = lo + (hi - lo) * np.clip(rgb.max(2) / 255.0 * 1.25 - 0.15, 0, 1)[..., None]
    rgb[mask] = tone[mask]
    out[..., :3] = rgb.clip(0, 255).astype(np.uint8)
    return out


def main():
    for frame in SHIELD_FRAMES:
        path = PLAYER / f"{frame}.png"
        if not path.exists():
            continue
        a = np.array(Image.open(path).convert("RGBA"))
        mask = shield_face(a)
        for shield, colours in SHIELD_FACES.items():
            Image.fromarray(repaint(a, mask, colours)).save(PLAYER / f"{frame}_{shield}.png")
    for frame, area in TOOL_AREAS.items():
        a = np.array(Image.open(PLAYER / f"{frame}.png").convert("RGBA"))
        mask = tool_mask(a, area)
        for tier in METALS:
            Image.fromarray(recolour(a, mask, tier)).save(PLAYER / f"{frame}_{tier}.png")
    print(f"wrote iron and gold copies of {len(TOOL_AREAS)} tool frames")


if __name__ == "__main__":
    main()
