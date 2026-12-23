# ENV-002 R3-A3: Final Pixel Cleanup (validation report)

**Status:** all strict checks pass. **Ready for ChatGPT's and your approval.** Nothing is integrated into the playable farm.

**What R3-A3 is:** R3-A2 with only the defect pixels from sections 3.1 and 3.2 of `env002_r3a2_destruction.md` corrected. No sprite was redrawn.

**Where it lives:** `assets/env/env002/r3a3/`.
- **R3-A2 is untouched** in `assets/env/env002/r3a2/`.
- **The corrected package** is `art/source/env/env002_r3a3/ENV002_R3A3_Natural_Destruction.zip`.

## 1. A correction to the R3-A2 report: 23 pixels, not 19

**What the R3-A2 report got wrong:** section 3.1 listed 18 pinholes by their top-left pixel. Four of those holes are 2 px wide, so the 18 holes contain **22** transparent pixels:

| Rock | Hole | Pixels |
| --- | --- | --- |
| large_02 | (49, 94) | (49, 94), (50, 94) |
| large_02 | (47, 95) | (47, 95), (48, 95) |
| mossy_02 | (49, 94) | (49, 94), (50, 94) |
| mossy_02 | (47, 95) | (47, 95), (48, 95) |

**What I did:** filled the whole of each listed hole, because filling only its first pixel would leave a 1 px hole that still fails. My summary's figure of "19 pixels" (18 + 1) counted holes, not pixels.

**The cleanup therefore changes 23 pixels:**
- 22 pinhole pixels filled;
- 1 speck cleared.

## 2. What changed

**Location:** all 23 pixels are in breaking frames, the 4th cell of each sheet (x 336–447). Coordinates are within that cell.

### Filled

Each pixel was filled with the most common colour among its opaque neighbours (up, down, left, right; diagonals only if none were opaque). So every new colour already exists next to it, and **no colour new to the rock was introduced**.

| Rock | Pixel → colour (RGB) |
| --- | --- |
| small_01 | (55, 96) → 219, 195, 174 |
| small_02 | (59, 101) → 63, 54, 81 |
| medium_01 | (49, 99) → 135, 105, 99 |
| medium_02 | (50, 97) → 199, 172, 144; (49, 98) → 156, 127, 110 |
| medium_03 | (50, 97) → 94, 73, 103; (49, 98) → 111, 81, 94 |
| medium_04 | (49, 98) → 65, 41, 80 |
| large_01 | (55, 77) → 190, 150, 172 |
| large_02 | (54, 71) → 206, 176, 158; (49, 94) → 92, 62, 104; (50, 94) → 92, 62, 104; (47, 95) → 92, 64, 103; (48, 95) → 73, 49, 92 |
| boulder_01 | (56, 96) → 107, 77, 115 |
| boulder_02 | (54, 56) → 212, 186, 118 |
| mossy_01 | (55, 82) → 196, 193, 14 |
| mossy_02 | (54, 71) → 127, 156, 10; (49, 94) → 147, 125, 81; (50, 94) → 152, 112, 111; (47, 95) → 110, 89, 77; (48, 95) → 147, 125, 81 |

### Cleared

- **cluster_04:** (57, 67), which was 40, 36, 37, made fully transparent. It was a single opaque pixel with no neighbours.

### Records

- **Change log:** every change, with its before and after values, is in `assets/env/env002/r3a3/cleanup_r3a3.json`.
- **Script:** `tools/r3a3_cleanup.py` made the changes. It reads R3-A2 and never writes to it, so running it again gives byte-identical files.

## 3. What didn't change

**Confirmed by an automated pixel-by-pixel comparison of all 17 sheets against R3-A2:** every pixel other than those 23 is identical. The check fails if any other pixel differs, or if any logged pixel is unchanged. As a result, all of these are unchanged:

- **Intact, cracked, heavily cracked and rubble:** every frame is unchanged; only breaking frames were touched.
- **Dimensions:** 560×112 sheets of five 112×112 cells.
- **Origin and baseline:** origin (56, 104); every stage ends on row 103.
- **Shadows:** the approved R1 shadow, with rubble's shrunk and faded as before.
- **Collision footprints:** the R1 footprints. Rocks block until rubble, and rubble is passable.
- **Y-sort:** the sort point is at the base in every stage.
- **Animation timing:** the stage frames and their order are the same. Timing is set by the game, not the art, and isn't changed.

**Manifest:** the same rectangles, origin and states. Each entry now also records `"revision": "R3-A3"` and `"derived_from": "R3-A2"`.

**Checksums:** listed in `CHECKSUMS.md5` and in `scripts/r3a_library.gd`.

## 4. Test results

**The full suite was run twice: 759 of 759 checks pass both times.**

**What's in the suite:** the R3-A3 checks replace the R3-A2 ones, so the count stays the same. R3-A2's files are kept for comparison but no longer tested; R3-A is still tested, with its defects reported as before.

**The R3-A3 checks (26), all passing:**
- **Files:**
  - all 17 sheets and the manifest match their checksums;
  - the sheets differ from R3-A2 only at the 23 logged pixels;
  - lossless import with no mipmaps;
  - 17 rocks × 5 frames, each 112×112, with origin (56, 104);
  - binary alpha.
- **Art:**
  - intact is pixel-identical to approved R1;
  - the crack stages keep the intact outline;
  - cracks grow from cracked to heavily cracked;
  - the crack stages add no holes;
  - rubble is smaller than the rock and within its width.
- **Strict art checks:**
  - no straight clear band;
  - nothing below row 103;
  - rubble on the base line;
  - no floating rubble;
  - **no loose specks** (failed in R3-A2);
  - **no pinholes in single rocks** (failed in R3-A2);
  - cracks dark enough to read.
- **Isolation:** used only by the validation scene, not by the farm, R1, R2 or mining.
- **Shadows:** R1 shadows in every stage.
- **Collision and Y-sort across all 85 frames:**
  - the sort point stays at the base;
  - shadows sit outside the Y-sorted layer;
  - rocks block from below, above, left and right until rubble;
  - walking past behind isn't blocked;
  - rubble is walked through;
  - debris never blocks.

## 5. Previews (`docs/env002_r3a3/`)

| File | Shows |
| --- | --- |
| `01_all_stages_1x.png`, `01b_all_stages_3x.png` | all 17 rocks: R1, then the five stages, at gameplay size and 3× |
| `02_five_grasses_intact_heavy_rubble_1x.png` | 9 rocks on all five grasses: intact, heavily cracked, rubble |
| `03_five_grasses_cracked_breaking_rubble_1x.png`, `03b_…_3x.png` | the same rocks: cracked, breaking, rubble |
| `05_collision_and_ysort_debug_4x.png` | farmers walked into rocks in every stage; rubble walked through |
| `06a_inspection_4x.png`, `06b_inspection_4x.png` | every stage at 4× on magenta. No defect markers remain; R3-A2's sheets had pinhole and speck rings. |
| `07_changed_pixels_8x.png` | every changed pixel at 8×, R3-A2 beside R3-A3, with the 23 pixels boxed |

## 6. Package contents

`art/source/env/env002_r3a3/ENV002_R3A3_Natural_Destruction.zip` holds 21 files:
- `sheets/<id>.png`: the 17 corrected sheets;
- `manifest.json`;
- `cleanup_r3a3.json`: the pixel change log;
- `CHECKSUMS.md5`;
- `README_r3a2_source.md`: the R3-A2 package README, for provenance.

**Not integrated into the playable farm**, as instructed. Waiting for approval.
