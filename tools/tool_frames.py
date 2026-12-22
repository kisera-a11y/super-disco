"""Makes iron and gold copies of the farmer's tool frames, so an upgraded
tool shows in his hands while he swings it.

The character sheet draws each tool's head in grey metal. This repaints the
metal of the tool (and only the tool: other grey bits, like highlights on his
face, are left alone) in iron blue or gold, keeping its light and shade.

Writes assets/sprites/player/<frame>_iron.png and <frame>_gold.png.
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
}
# Metal colours: (shadow, highlight).
METALS = {"iron": ((60, 80, 120), (190, 215, 245)), "gold": ((150, 90, 20), (255, 224, 100))}


def tool_mask(a, area):
    rgb = a[..., :3].astype(float)
    grey = (a[..., 3] > 0) & ((rgb.max(2) - rgb.min(2)) < 42) & (rgb.max(2) > 95)
    labels, _ = ndimage.label(grey)
    keep = np.zeros_like(grey)
    for i, sl in enumerate(ndimage.find_objects(labels), 1):
        part = labels[sl] == i
        if part.sum() >= 6 and sl[1].start >= area[0] and sl[0].start >= area[1]:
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


def main():
    for frame, area in TOOL_AREAS.items():
        a = np.array(Image.open(PLAYER / f"{frame}.png").convert("RGBA"))
        mask = tool_mask(a, area)
        for tier in METALS:
            Image.fromarray(recolour(a, mask, tier)).save(PLAYER / f"{frame}_{tier}.png")
    print(f"wrote iron and gold copies of {len(TOOL_AREAS)} tool frames")


if __name__ == "__main__":
    main()
