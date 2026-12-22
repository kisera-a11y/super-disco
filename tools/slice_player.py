"""Cuts the main character's animation sheet (art/source/player_sheet.png) into
frames, and writes scripts/player_frames.gd: where each frame's feet are, and
which frames make up each animation the game plays.

Every frame on the sheet is cut (assets/sprites/player/<section>_<n>.png), even
those the game doesn't use yet (climbing, magic, fishing...). Frames are
numbered left to right, top row first, within each labelled panel.

The sheet draws the character at slightly different sizes from row to row, so
each panel row has its own scale (REF: how tall he stands in that row) to keep
him the same size in every animation.

    python3 tools/slice_player.py   (needs Pillow, NumPy and SciPy)
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

SRC = "art/source/player_sheet.png"
# His true front view (facing you), from separate sheets with real
# transparency, in the newer art style. Each sheet: its frames in rows, left
# to right, cut as <name>_0, <name>_1... and how tall he stands in it (sheet
# pixels; a standing frame, hair to boots), so every sheet comes out the same
# size as the walk. art/source/player_front_plan.png is the planned full set
# (a reference, not cut).
FRONT_SHEETS = {
    "front_walk": ("art/source/player_front_walk.png", 411),
    "front_hoe": ("art/source/player_front_hoe.png", 332),
    "front_shield": ("art/source/player_front_shield.png", 328),
    "front_sword": ("art/source/player_front_sword.png", 276),
    # Walking in all four directions, one row each: down, up, left, right
    # (cut as walk4_0..31: down 0-7, up 8-15, left 16-23, right 24-31).
    "walk4": ("art/source/player_walk_4dir.png", 242),
}
# Sheets whose frames are each lined up on their own body and feet (walks),
# rather than on the sheet's grid (actions, where the swing moves him).
FRONT_LOOSE = ["front_walk", "walk4"]
# Standing height in game pixels (the walk is scaled by 46/398).
FRONT_HEIGHT = 411 * 46 / 398
OUT = "assets/sprites/player"
GD = "scripts/player_frames.gd"
# Height of the farmer standing, in game pixels.
STAND = 50

# Panels: (x0, y0, x1, y1) on the sheet, and how tall he stands in each of its
# rows, top to bottom (sheet pixels; the last one carries on for further rows).
SECTIONS = {
    "idle": ((10, 38, 425, 244), (68, 56, 57)), "walk": ((430, 38, 815, 244), (65, 55, 52)),
    "run": ((820, 38, 1150, 244), (65, 57, 57)), "run_extra": ((1160, 38, 1240, 244), (62, 56, 58)),
    "sit": ((1250, 38, 1532, 108), (62, 62)), "kneel": ((1250, 148, 1532, 220), (62, 62)),
    "jump": ((10, 278, 307, 428), (64, 64)), "fall": ((315, 278, 705, 428), (60, 60)),
    "climb": ((712, 278, 945, 428), (64, 62)), "hurt": ((952, 279, 1240, 428), (58, 56)),
    "emote": ((1248, 279, 1532, 428), (60, 58)),
    "slash": ((12, 490, 175, 632), (62, 59)), "thrust": ((178, 490, 335, 632), (62, 56)),
    "spin": ((337, 490, 550, 632), (60, 58)), "upward": ((552, 490, 688, 632), (62, 56)),
    "downward": ((690, 490, 828, 632), (62, 58)),
    "bow_aim": ((845, 490, 955, 632), (62, 56)), "bow_shoot": ((957, 490, 1065, 632), (60, 56)),
    "bow_draw": ((1067, 490, 1172, 632), (62, 58)),
    "cast": ((1188, 490, 1305, 632), (62, 60)), "charge": ((1307, 490, 1420, 632), (62, 60)),
    "release": ((1422, 490, 1532, 632), (60, 58)),
    "hoe": ((10, 698, 130, 822), (58, 54)), "water": ((132, 698, 283, 822), (58, 53)),
    "pickaxe": ((285, 698, 405, 822), (57, 53)), "axe": ((407, 698, 533, 822), (58, 53)),
    "scythe": ((535, 698, 662, 822), (59, 53)), "fish": ((675, 698, 808, 822), (57, 53)),
    "net": ((810, 698, 898, 822), (57, 53)), "sickle": ((900, 698, 1012, 822), (57, 53)),
    "hammer": ((1014, 698, 1102, 822), (57, 53)),
    "push": ((1108, 698, 1205, 822), (56, 55)), "pull": ((1207, 698, 1286, 822), (56, 55)),
    "dig": ((1288, 698, 1366, 822), (63, 58)), "use": ((1368, 698, 1446, 822), (63, 58)),
    "open": ((1448, 698, 1532, 822), (60, 55)),
    "talk": ((10, 880, 117, 1012), (56, 54)), "look": ((119, 880, 203, 1012), (54, 54)),
    "wave": ((205, 880, 296, 1012), (55, 53)), "point": ((298, 880, 390, 1012), (56, 53)),
    "cheer": ((392, 880, 486, 1012), (54, 54)), "check": ((488, 880, 575, 1012), (54, 52)),
    "turn": ((588, 880, 690, 1012), (53, 53)), "dash": ((692, 880, 838, 1012), (53, 53)),
    "roll": ((840, 880, 946, 1012), (45, 45)), "slide": ((948, 880, 1060, 1012), (53, 53)),
    # On horseback: the rider is drawn bigger here.
    "mount": ((1068, 888, 1405, 1012), (70, 70)), "dismount": ((1413, 880, 1532, 1012), (78, 85)),
}
# Panels where two frames touch and need pulling apart.
SPLIT_WIDE = {"thrust", "water", "roll", "dismount"}
NO_SPLIT_TALL = {"mount", "dismount"}
CH_W, CH_H = 50, 72

# The animations the game plays: frames (section_n), frames per second, and
# whether it loops. Every frame faces right; the game mirrors them for left.
ANIMS = {
    # Standing and walking. "down" uses the front-view sheet (front_walk_*),
    # which the game doesn't mirror; the rest face right.
    # Standing, walking and running: the four-direction walk sheet in the new
    # style (down 0-7, up 8-15, right 24-31; the game mirrors right for left).
    # Running plays the walk faster.
    "idle_down": (["walk4_0"], 1.0, True),
    "idle_side": (["walk4_24"], 1.0, True),
    "idle_up": (["walk4_8"], 1.0, True),
    "walk_side": ([f"walk4_{i}" for i in range(24, 32)], 10.0, True),
    "walk_down": ([f"walk4_{i}" for i in range(0, 8)], 10.0, True),
    "walk_up": ([f"walk4_{i}" for i in range(8, 16)], 10.0, True),
    "run_side": ([f"walk4_{i}" for i in range(24, 32)], 16.0, True),
    "run_down": ([f"walk4_{i}" for i in range(0, 8)], 16.0, True),
    "run_up": ([f"walk4_{i}" for i in range(8, 16)], 16.0, True),
    "roll": (["roll_0", "roll_1", "roll_2", "roll_4"], 0.0, False),
    # Front view (facing down), from the newer front sheets. The sword sheet has
    # its sword drawn in, so the game uses it only for swords (see player.gd),
    # and the shield sheet draws the Blue Buckler (tools/tool_frames.py makes
    # copies in the other shields' colours).
    "hoe_front": (["front_hoe_5", "front_hoe_7", "front_hoe_9", "front_hoe_10", "front_hoe_11", "front_hoe_12"], 0.0, False),
    "sword_front": (["front_sword_4", "front_sword_6", "front_sword_7", "front_sword_8", "front_sword_9", "front_sword_11"], 0.0, False),
    "block_front": (["front_shield_8", "front_shield_9"], 2.0, True),
    # Tools (played over the length of the swing).
    "hoe": (["hoe_0", "hoe_1", "hoe_3"], 0.0, False),
    "water": (["water_2", "water_3", "water_4"], 0.0, False),
    "axe": (["axe_0", "axe_1", "axe_3"], 0.0, False),
    "pickaxe": (["pickaxe_0", "pickaxe_2", "pickaxe_3"], 0.0, False),
    "scythe": (["scythe_0", "scythe_1", "scythe_3"], 0.0, False),
    "hammer": (["hammer_0", "hammer_1"], 0.0, False),
    # Weapons. The sheet's own sword attacks have a sword drawn in, so melee
    # swings use empty-handed poses instead and the game puts the equipped
    # weapon in his hand (see HANDS): wind-up, strike, follow-through.
    "slash": (["emote_4", "point_1", "use_0"], 0.0, False),
    "slash_b": (["use_0", "point_1", "emote_4"], 0.0, False),
    "slash_up": (["use_0", "point_1", "emote_4"], 0.0, False),
    "slash_down": (["emote_4", "point_1", "use_0"], 0.0, False),
    "thrust": (["pull_0", "point_1", "point_1"], 0.0, False),
    # Turning on the spot: side, back, other side, front (the game mirrors the third).
    "spin": (["point_1", "idle_13", "point_1", "idle_3"], 0.0, False),
    # Only one bow, so the sheet's bow frames are kept as drawn.
    "bow": (["bow_aim_1", "bow_draw_0", "bow_shoot_0"], 0.0, False),
    # Fishing: line out and waiting, a fish on (rod bent), and pulling it out.
    "fish_wait": (["fish_0"], 1.0, True),
    "fish_bite": (["fish_1", "fish_0"], 8.0, True),
    "fish_reel": (["fish_1", "net_0"], 0.0, False),
    # Shield raised, seen from the side: braced, both hands forward.
    "block_side": (["push_0"], 1.0, True),
    # Reactions and actions.
    "hurt": (["hurt_5", "hurt_6", "hurt_7"], 10.0, False),
    "kneel": (["kneel_1", "kneel_2"], 6.0, False),
    "use": (["use_0"], 4.0, False),
    "open": (["open_0", "open_1"], 5.0, False),
    "cheer": (["cheer_0", "cheer_1"], 4.0, True),
    "sit": (["sit_0"], 1.0, True),
    # On horseback, and getting down.
    "ride_still": (["mount_1"], 1.0, True),
    "ride": (["mount_0", "mount_1", "mount_2", "mount_1"], 9.0, True),
    "dismount": (["dismount_0", "dismount_1"], 0.0, False),
}


# Where his hand is in the frames weapons and shields are held in (pixels in
# the cut frame, facing right).
HANDS = {
    "emote_4": (3, 20), "point_1": (35, 30), "use_0": (28, 36), "pull_0": (27, 32), "push_0": (33, 20),
}

# Where the fishing line leaves the rod in the fishing frames (pixels, facing right).
TIPS = {"fish_0": (88, 18), "fish_1": (109, 35), "net_0": (52, 4)}


def difference(im):
    """How far each pixel is from the panel's soft background (glows and
    gradients, blurred out), worked out inside each panel so the bright panel
    borders don't leak in."""
    d = np.zeros(im.shape[:2], np.float32)
    for (x0, y0, x1, y1), _ in SECTIONS.values():
        part = im[y0:y1, x0:x1]
        h, w = part.shape[:2]
        small = np.asarray(Image.fromarray(part.astype(np.uint8)).resize((max(1, w // 3), max(1, h // 3)), Image.BOX))
        bg = np.stack([ndimage.median_filter(small[..., c].astype(np.float32), size=21, mode="nearest")
                       for c in range(3)], -1)
        bg = np.asarray(Image.fromarray(bg.astype(np.uint8)).resize((w, h), Image.BILINEAR)).astype(np.float32)
        d[y0:y1, x0:x1] = np.abs(part - bg).sum(2)
    return d


def runs(profile, mingap, minlen):
    out, start, gap, end = [], None, 0, 0
    for i, v in enumerate(profile):
        if v > 0:
            if start is None:
                start = i
            gap, end = 0, i
        elif start is not None:
            gap += 1
            if gap >= mingap:
                if end - start + 1 >= minlen:
                    out.append((start, end + 1))
                start = None
    if start is not None and end - start + 1 >= minlen:
        out.append((start, end + 1))
    return out


def split(m, axis, size):
    """Splits a run that's about two characters long at its emptiest line."""
    prof = m.sum(1) if axis == 0 else m.sum(0)
    n = len(prof)
    if n < size * 1.55:
        return [(0, n)]
    k = max(2, round(n / size))
    cuts = [0]
    for j in range(1, k):
        c = int(n * j / k)
        lo, hi = max(1, c - size // 3), min(n - 1, c + size // 3)
        cuts.append(lo + int(np.argmin(prof[lo:hi])))
    cuts.append(n)
    return list(zip(cuts[:-1], cuts[1:]))


def clean(m):
    """Drops panel borders and specks from a mask."""
    lab, _ = ndimage.label(m)
    keep = np.zeros_like(m)
    for i, sl in enumerate(ndimage.find_objects(lab)):
        h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
        area = (lab[sl] == i + 1).sum()
        if area < 25 or (h <= 4 and w > 30) or (w <= 4 and h > 30):
            continue
        if area < 0.12 * h * w and max(h, w) > 60:
            continue
        keep |= lab == i + 1
    return keep


def is_character(rgb, mask):
    """True if the cut has him in it (the red bandana), not just an effect."""
    px = rgb[mask]
    red = (px[:, 0] > 140) & (px[:, 1] < 80) & (px[:, 2] < 80)
    return red.sum() >= 25 and mask.any(1).sum() >= 30


def find_frames(im, d):
    strict = d > 90
    frames = {}
    for name, ((x0, y0, x1, y1), _) in SECTIONS.items():
        m = clean(strict[y0:y1, x0:x1])
        boxes = []
        for r0, r1 in runs(m.sum(1), 4, 12):
            for c0, c1 in runs(m[r0:r1].sum(0), 3, 6):
                tall = split(m[r0:r1, c0:c1], 0, 999 if name in NO_SPLIT_TALL else CH_H)
                for a0, a1 in tall:
                    sub = m[r0 + a0:r0 + a1, c0:c1]
                    wide = split(sub, 1, CH_W + 16) if name in SPLIT_WIDE else [(0, c1 - c0)]
                    for b0, b1 in wide:
                        s2 = sub[:, b0:b1]
                        ys, xs = np.where(s2.any(1))[0], np.where(s2.any(0))[0]
                        if len(ys):
                            boxes.append([x0 + c0 + b0 + xs[0], y0 + r0 + a0 + ys[0],
                                          x0 + c0 + b0 + xs[-1] + 1, y0 + r0 + a0 + ys[-1] + 1])
        frames[name] = in_rows(boxes)
    return frames


def in_rows(boxes):
    """Sorts boxes into rows (top to bottom), each left to right. Returns
    [(row index, box)]."""
    boxes = sorted(boxes, key=lambda b: (b[1] + b[3]) / 2)
    rows = []
    for b in boxes:
        c = (b[1] + b[3]) / 2
        if rows and abs(c - rows[-1][-1][0]) < 30:
            rows[-1].append((c, b))
        else:
            rows.append([(c, b)])
    return [(r, b) for r, row in enumerate(rows) for _, b in sorted(row, key=lambda cb: cb[1][0])]


def cut(im, d, box):
    x0, y0, x1, y1 = box[0] - 2, box[1] - 2, box[2] + 2, box[3] + 2
    m = d[y0:y1, x0:x1] > 45
    m = ndimage.binary_closing(m, np.ones((2, 2)))
    # Fill small gaps inside him, but not big ones (like the space inside a drawn bow).
    holes, nh = ndimage.label(ndimage.binary_fill_holes(m) & ~m)
    if nh:
        hs = ndimage.sum(np.ones_like(holes), holes, range(1, nh + 1))
        m |= np.isin(holes, [k + 1 for k, v in enumerate(hs) if v < 60])
    lab, n = ndimage.label(m)
    if n > 1:
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        m = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s >= sizes.max() * 0.04])
    # A panel's bottom border sometimes clings to his feet.
    for r in range(m.shape[0] - 1, max(m.shape[0] - 8, 0), -1):
        if m[r].mean() > 0.6:
            m[r:] = False
    return im[y0:y1, x0:x1], m, (x0, y0)


def merge_effects(im, d, frames):
    """Effects cut out on their own (sword swooshes, arrows, stars, splashes)
    join the frame of the character nearest them."""
    out = {}
    for name, rowed in frames.items():
        chars, effects = [], []
        for r, b in rowed:
            rgb, m, _ = cut(im, d, b)
            (chars if is_character(rgb, m) else effects).append([r] + list(b))
        if not chars:
            out[name] = rowed
            continue
        for e in effects:
            ec = ((e[1] + e[3]) / 2, (e[2] + e[4]) / 2)
            def dist(c):
                # Prefer the character the effect is in front of (to its right).
                dx = ec[0] - (c[1] + c[3]) / 2
                dy = ec[1] - (c[2] + c[4]) / 2
                return abs(dy) * 2 + (abs(dx) if dx > 0 else abs(dx) * 3)
            c = min(chars, key=dist)
            c[1], c[2], c[3], c[4] = min(c[1], e[1]), min(c[2], e[2]), max(c[3], e[3]), max(c[4], e[4])
        # Renumber the rows that are left, top to bottom.
        row_ids = sorted({c[0] for c in chars})
        out[name] = [(row_ids.index(c[0]), c[1:]) for c in chars]
    return out


def anchor(rgb, m):
    """His feet: the bottom of the character, under the middle of his head."""
    lab, n = ndimage.label(m)
    best, best_red = 1, -1
    for i in range(1, n + 1):
        px = rgb[lab == i]
        red = ((px[:, 0] > 140) & (px[:, 1] < 80) & (px[:, 2] < 80)).sum()
        if red > best_red:
            best, best_red = i, red
    body = lab == best
    ys = np.where(body.any(1))[0]
    top, bottom = ys[0], ys[-1]
    head = body[top:top + max(4, int((bottom - top) * 0.3))]
    hp = rgb[top:top + head.shape[0]]
    not_red = ~((hp[..., 0] > 140) & (hp[..., 1] < 80) & (hp[..., 2] < 80))
    xs = np.where(head & not_red)[1]
    if len(xs) == 0:
        xs = np.where(head)[1]
    return float(np.median(xs)), float(bottom + 1), float(bottom - top + 1)


def front_frames(im):
    """Finds the frames on a front sheet by its transparency: everything
    joined up (a swoosh, the tool, dirt flying) goes with the nearest figure.
    Returns (row, mask) for each, top row first, left to right."""
    solid = im[..., 3] > 160
    lab, n = ndimage.label(ndimage.binary_dilation(solid, iterations=5))
    slices = ndimage.find_objects(lab)
    heights = [sl[0].stop - sl[0].start for sl in slices]
    tall = [i for i, sl in enumerate(slices, 1) if heights[i - 1] > max(heights) * 0.6]
    figure_h = float(np.median([heights[i - 1] for i in tall]))
    owner = {i: i for i in tall}
    for i, sl in enumerate(slices, 1):
        if i in owner:
            continue
        cy, cx = (sl[0].start + sl[0].stop) / 2, (sl[1].start + sl[1].stop) / 2
        def dist(j):
            t = slices[j - 1]
            return abs(cy - (t[0].start + t[0].stop) / 2) + abs(cx - (t[1].start + t[1].stop) / 2)
        nearest = min(tall, key=dist)
        if dist(nearest) < figure_h * 0.8:
            owner[i] = nearest
    frames = []
    for j in tall:
        mask = solid & np.isin(lab, [i for i, o in owner.items() if o == j])
        ys, xs = np.where(mask)
        frames.append([ys.mean(), xs.mean(), mask])
    # Rows: a new row starts where the figures' middles jump down.
    frames.sort(key=lambda f: f[0])
    row, last = 0, frames[0][0]
    for f in frames:
        if f[0] - last > figure_h / 2:
            row += 1
        last = f[0]
        f[0] = row
    frames.sort(key=lambda f: (f[0], f[1]))
    return [(r, mask) for r, _, mask in frames]


def body_x(mask):
    """The middle of his body: his chest and hips (the headband's tail sticks
    out to one side, and tools and swooshes stick out further)."""
    ys = np.where(mask.any(1))[0]
    top, bottom = ys[0], ys[-1]
    rows = mask[top + int((bottom - top) * 0.35):top + int((bottom - top) * 0.7)]
    return float(np.median(np.where(rows)[1]))


def cut_front(anchors):
    """Cuts the front-view sheets, all to the same scale as the walk.

    The walk's feet are where his boots touch the ground under his body. On
    the other sheets everything in a row stands on the same line (the lowest
    figure bottom in the row: tools and dirt only reach lower), and each frame
    keeps its place in the sheet's grid, so a swing doesn't jitter."""
    for name, (path, stand) in FRONT_SHEETS.items():
        im = np.asarray(Image.open(path).convert("RGBA"))
        scale = FRONT_HEIGHT / stand
        frames = front_frames(im)
        per_row = max(1, len(frames) // (1 + max(r for r, _ in frames)))
        cell = im.shape[1] / per_row
        bottoms = {}
        for row, m in frames:
            b = np.where(m.any(1))[0][-1] + 1
            bottoms[row] = min(bottoms.get(row, b), b)
        shift = body_x(frames[0][1]) - cell / 2
        for i, (row, m) in enumerate(frames):
            part = im.copy()
            part[..., 3] = np.where(m, 255, 0)
            img = Image.fromarray(part, "RGBA")
            box = img.getbbox()
            img = img.crop(box)
            if name in FRONT_LOOSE:
                ax, ay = body_x(m) - box[0], float(img.height)
            else:
                ax = (i % per_row) * cell + cell / 2 + shift - box[0]
                ay = bottoms[row] - box[1]
            w, h = max(1, round(img.width * scale)), max(1, round(img.height * scale))
            img = img.resize((w, h), Image.LANCZOS)
            px = np.asarray(img).copy()
            px[..., 3] = np.where(px[..., 3] > 110, 255, 0)
            Image.fromarray(px, "RGBA").save(f"{OUT}/{name}_{i}.png")
            anchors[f"{name}_{i}"] = (round(ax * scale, 1), float(h) if name in FRONT_LOOSE else round(ay * scale, 1))
        print(f"cut {len(frames)} {name} frames")


def main():
    im = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32)
    d = difference(im)
    frames = merge_effects(im, d, find_frames(im, d))
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith(".png"):
            os.remove(os.path.join(OUT, f))
    anchors = {}
    for name, boxes in frames.items():
        refs = SECTIONS[name][1]
        for i, (row, b) in enumerate(boxes):
            rgb, m, _ = cut(im, d, b)
            ax, ay, _ = anchor(rgb, m)
            ref = refs[min(row, len(refs) - 1)]
            scale = STAND / ref
            rgba = np.dstack([rgb, m * 255]).astype(np.uint8)
            img = Image.fromarray(rgba, "RGBA")
            bbox = img.getbbox()
            img = img.crop(bbox)
            ax, ay = ax - bbox[0], ay - bbox[1]
            w, h = max(1, round(img.width * scale)), max(1, round(img.height * scale))
            img = img.resize((w, h), Image.LANCZOS)
            # Crisp edges: no half-see-through fringe after scaling.
            a = np.asarray(img).copy()
            a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
            Image.fromarray(a, "RGBA").save(f"{OUT}/{name}_{i}.png")
            anchors[f"{name}_{i}"] = (round(ax * scale, 1), round(ay * scale, 1))
    cut_front(anchors)
    counts = {k: len(v) for k, v in frames.items()}
    print(f"cut {sum(counts.values())} frames:", " ".join(f"{k} {n}" for k, n in counts.items()))
    missing = [f for frames_, _, _ in ANIMS.values() for f in frames_ if f not in anchors]
    if missing:
        raise SystemExit(f"animation frames not on the sheet: {missing}")
    with open(GD, "w") as g:
        g.write("## Generated by tools/slice_player.py from art/source/player_sheet.png:\n")
        g.write("## edit the script and run it again, don't edit this file.\n\n")
        g.write("## Every frame cut from the sheet (assets/sprites/player/<name>.png) and\n")
        g.write("## where his feet are in it (pixels). All frames face right, except the\n")
        g.write("## front view (front_walk_*), which faces you and isn't mirrored.\n")
        g.write("const FRAMES := {\n")
        for k, (ax, ay) in anchors.items():
            g.write(f'\t"{k}": Vector2({ax}, {ay}),\n')
        g.write("}\n\n")
        g.write("## Where his hand is in the frames he holds a weapon or shield in (pixels).\n")
        g.write("const HANDS := {\n")
        for k, (hx, hy) in HANDS.items():
            g.write(f'\t"{k}": Vector2({hx}, {hy}),\n')
        g.write("}\n\n")
        g.write("## Where the fishing line leaves the rod in the fishing frames (pixels).\n")
        g.write("const TIPS := {\n")
        for k, (tx, ty) in TIPS.items():
            g.write(f'\t"{k}": Vector2({tx}, {ty}),\n')
        g.write("}\n\n")
        g.write("## The animations the game plays: frames, frames per second (0: spread over\n")
        g.write("## the action's length), and whether it loops.\n")
        g.write("const ANIMS := {\n")
        for k, (fr, fps, loop) in ANIMS.items():
            names = ", ".join(f'"{f}"' for f in fr)
            g.write(f'\t"{k}": {{"frames": [{names}], "fps": {fps}, "loop": {"true" if loop else "false"}}},\n')
        g.write("}\n")


if __name__ == "__main__":
    main()
    # Iron and gold copies of the tool frames (for upgraded tools).
    import tool_frames
    tool_frames.main()
