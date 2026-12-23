#!/usr/bin/env python3
"""ENV-002 R3-A3: the final pixel cleanup of R3-A2, and nothing else.

Reads assets/env/env002/r3a2/ (never changed) and writes
assets/env/env002/r3a3/ with:
  - the 18 pinholes from docs/env002_r3a2_destruction.md section 3.1 filled
    (22 pixels: four of the holes are 2 px wide), each with the most common
    colour among its opaque 4-neighbours (8-neighbours if none), so no new
    colour is introduced;
  - the loose opaque pixel at (57, 67) in cluster_04's breaking frame cleared
    (section 3.2).
Coordinates are within the 112 x 112 breaking cell (x 336..447 on a sheet).
Every other pixel is copied unchanged. It also writes the manifest (marked
as R3-A3), a JSON log of every changed pixel, and checksums.

Usage: python3 tools/r3a3_cleanup.py
"""
import collections
import hashlib
import json
import os
import shutil

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets/env/env002/r3a2")
DST = os.path.join(ROOT, "assets/env/env002/r3a3")
CELL_X = 3 * 112  # the breaking frame

PINHOLES = {
	"small_01": [(55, 96)],
	"small_02": [(59, 101)],
	"medium_01": [(49, 99)],
	"medium_02": [(50, 97), (49, 98)],
	"medium_03": [(50, 97), (49, 98)],
	"medium_04": [(49, 98)],
	"large_01": [(55, 77)],
	"large_02": [(54, 71), (49, 94), (47, 95)],
	"boulder_01": [(56, 96)],
	"boulder_02": [(54, 56)],
	"mossy_01": [(55, 82)],
	"mossy_02": [(54, 71), (49, 94), (47, 95)],
}
SPECKS = {"cluster_04": [(57, 67)]}


def fill_colour(cell, x, y):
	"""The most common opaque neighbour colour (4-neighbours first)."""
	for offsets in ([(-1, 0), (1, 0), (0, -1), (0, 1)],
			[(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]):
		cols = [tuple(cell[y + dy, x + dx]) for dx, dy in offsets if cell[y + dy, x + dx][3] == 255]
		if cols:
			counts = collections.Counter(cols)
			best = max(counts.values())
			tied = [c for c in cols if counts[c] == best]
			# Ties: the colour closest to the neighbours' mean, in listed order.
			mean = np.mean([c[:3] for c in cols], axis=0)
			return min(dict.fromkeys(tied), key=lambda c: float(np.sum((np.array(c[:3]) - mean) ** 2)))
	raise ValueError("no opaque neighbour at %d,%d" % (x, y))


def main():
	os.makedirs(os.path.join(DST, "sheets"), exist_ok=True)
	manifest = json.load(open(os.path.join(SRC, "manifest.json")))
	log = []
	for e in manifest:
		rid = e["id"]
		img = np.array(Image.open(os.path.join(SRC, "sheets", e["file"])).convert("RGBA"))
		cell = img[:, CELL_X:CELL_X + 112]
		for (x, y) in PINHOLES.get(rid, []):
			holes, _ = ndimage.label(cell[..., 3] == 0)
			pixels = sorted(zip(*np.nonzero(holes == holes[y, x])), key=lambda p: (p[0], p[1]))
			assert cell[y, x][3] == 0 and len(pixels) <= 2, (rid, x, y)
			# Fill in order, so a 2 px hole's second pixel sees the first.
			for (py, px) in pixels:
				c = fill_colour(cell, px, py)
				cell[py, px] = c
				log.append({"id": rid, "frame": "breaking", "x": int(px), "y": int(py), "change": "filled", "rgba": [int(v) for v in c]})
		for (x, y) in SPECKS.get(rid, []):
			assert cell[y, x][3] == 255, (rid, x, y)
			lab, _ = ndimage.label(cell[..., 3] > 0, structure=np.ones((3, 3)))
			assert (lab == lab[y, x]).sum() == 1, "not an isolated pixel"
			log.append({"id": rid, "frame": "breaking", "x": x, "y": y, "change": "cleared", "rgba_was": [int(v) for v in cell[y, x]]})
			cell[y, x] = (0, 0, 0, 0)
		Image.fromarray(img, "RGBA").save(os.path.join(DST, "sheets", e["file"]), optimize=False)
		e["revision"] = "R3-A3"
		e["derived_from"] = "R3-A2"
	with open(os.path.join(DST, "manifest.json"), "w") as f:
		json.dump(manifest, f, indent=1)
		f.write("\n")
	with open(os.path.join(DST, "cleanup_r3a3.json"), "w") as f:
		json.dump({"source": "R3-A2", "changed_pixels": log}, f, indent=1)
		f.write("\n")
	shutil.copy(os.path.join(SRC, "README_r3a2.md"), os.path.join(DST, "README_r3a2_source.md"))
	sums = {}
	for name in ["manifest.json"] + ["sheets/" + e["file"] for e in manifest]:
		sums[name] = hashlib.md5(open(os.path.join(DST, name), "rb").read()).hexdigest()
	with open(os.path.join(DST, "CHECKSUMS.md5"), "w") as f:
		for k, v in sums.items():
			f.write("%s  %s\n" % (v, k))
	print("changed pixels:", len(log))
	for k, v in sums.items():
		print('\t\t\t"%s": "%s",' % (k, v))


if __name__ == "__main__":
	main()
