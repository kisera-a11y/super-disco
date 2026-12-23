# ENV-002 R3-A: Natural Rock Destruction (validation report)

**Status:** validated in an isolated scene. **Not ready for approval:** the breaking and rubble stages need corrections (section 4).
**Package:** `ENV002_R3A_Natural_Destruction.zip` (17 sheets, a manifest and a README).

**Unchanged:**
- the approved R1 assets;
- the playable farm;
- the R2 mineral deposits;
- mining progression, drops and the inventory.

## 1. Summary

**Passed:**

| Item | Result |
| --- | --- |
| Original rock appearance and gameplay scale | **Pass.** All 17 intact stages are the approved R1 sprites pixel for pixel, at native scale on the same base line. |
| Positioning through the five stages | **Pass for intact, cracked and heavily cracked:** the outline doesn't move by a pixel. Breaking and rubble have defects 4.2 and 4.3. |
| Transparency | **Pass:** only fully clear or fully opaque pixels; no labels, borders or checkerboards. |
| Pixel density | **Pass:** the R1 pixels are kept, and the crack pixels are drawn at the same 1 px scale. |
| Progressive cracking | **Pass:** cracks grow from cracked to heavily cracked on every rock. They're hard to see at gameplay size (4.4). |
| Contact shadows | **Pass:** every stage uses the approved R1 shadow. For rubble it's shrunk to 60% and faded to 60%, about the same centre. These values are provisional, as the README asked. |
| Collision and Y-sort | **Pass in every stage of every rock.** Rocks block from all four sides until rubble; farmers sort in front from below and behind from above; walking past behind isn't blocked. debris_04 never blocks, as in R1. |
| Collision removed at rubble | **Pass:** rubble has no collision and is walked straight through. |
| Five grasses | **Pass:** maintained, meadow, shaded, wild and flowered, with no fringe or halo. |

**Needs correction:**

| Item | Result |
| --- | --- |
| Edge quality | Breaking-stage edges are cut along straight lines (4.1); see also the specks in 4.5. |
| Fragmentation | The breaking stage is split by a straight cut (4.1) and sinks below the base (4.2). The rubble is a hollow crescent, with pieces standing clear of the base (4.3). |

**Automated checks:** 19 new, all passing. The full suite is 733 checks, passing on two runs.

**Report-only checks:** the art defects below are printed as "KNOWN ART DEFECT R3-A" instead of failing. Their entries are in `KNOWN_R3A_DEFECTS` in `tests/smoke_test.gd`; delete an entry to make its check strict once corrected art arrives.

## 2. Imported assets

**Location:** `assets/env/env002/r3a/`, all byte-for-byte as supplied.
- `sheets/<id>.png`: 17 sheets of 560×112, five 112×112 cells each;
- `manifest.json`;
- `README_r3a.md`, the package README.

**Rocks covered:** small_01, small_02, medium_01–04, large_01, large_02, boulder_01, boulder_02, mossy_01, mossy_02, cluster_01–04, and debris_04.

**Origin:** (56, 104) in every cell. The base is row 103.

**Import settings:** lossless, no mipmaps, nearest filtering.

**MD5s:** all 18 are recorded in `scripts/r3a_library.gd` and checked by the tests.

## 3. Implementation (validation only)

| File | What it does |
| --- | --- |
| `scripts/r3a_library.gd` | Reads the manifest. It builds a rock in any stage from the R1 body, footprint and shadow, with the stage's frame at the shared origin. At rubble it switches collision off and shrinks the shadow. |
| `scripts/r3a_test.gd`, `scenes/r3a_test.tscn` | The validation scene, built on the R1 rock scene. It has three layouts: `stages`, `grasses` and `debug`. It also holds the automated walk checks for every rock and stage. |
| `tests/smoke_test.gd` | `_r3a_checks()`: the file, manifest, pixel, shadow, collision and Y-sort checks. |

**What it reuses:** the footprint and shadow from R1, because the intact frames are R1 exactly and the origins line up.

**Not wired in:** nothing in the game uses R3-A. The farm, the R1 library, the R2 deposits and the player don't reference it, and a check confirms this.

## 4. Defects (for ChatGPT)

Coordinates are within each 112×112 cell. The base is row 103. The marked 4× sheets are `06a_defects_4x.png` and `06b_defects_4x.png`.

### 4.1 Breaking: a straight clear band through every rock

- **What's wrong:** in all 17 breaking frames, a 3-row band is fully transparent across the whole rock, as if sliced with a ruler.
  - Grass shows through it in a perfectly straight line.
  - With the vertical zig-zag split on top, it reads as mechanically cut rather than broken.
- **Rows affected:**

| Rows | Rocks |
| --- | --- |
| 85–87 | boulder_02 |
| 88–90 | boulder_01 |
| 90–92 | large_02, mossy_02 |
| 91–93 | cluster_04 |
| 92–94 | large_01, cluster_02 |
| 93–95 | cluster_03 |
| 94–96 | mossy_01, cluster_01 |
| 95–97 | medium_02, medium_03 |
| 96–98 | medium_04 |
| 97–99 | medium_01 |
| 98–100 | small_02 |
| 99–101 | small_01, debris_04 |

- **Request:** break the rock along irregular fracture lines that follow the stone's own facets. Narrow gaps that vary in width are fine, but not a full-width straight cut.

### 4.2 Breaking: the lower part sinks below the base

- **What's wrong:** in all 17 breaking frames, the lower slab is moved down 2 px, so it ends on row 105.
- **Effect:** for that frame, the rock drops below its contact shadow and sort line.
- **Request:** keep every stage's lowest pixels on row 103. Fragments can spread sideways or up, but not below the base.

### 4.3 Rubble shape

- **Hollow crescent:** the rubble is the rock's outer edge with the middle removed. On the larger rocks it reads as a "U" or a hook rather than a heap of broken stone; this is clearest on boulder_01, boulder_02, large_01 and large_02.
- **Pieces standing clear of the base:** in 12 rocks, a separate chunk ends 7 px or more above the base, at row 96 or higher, with nothing below it. It reads as floating, or as a stone standing behind with no contact. The rocks are:
  - small_01, small_02;
  - medium_01 to medium_04;
  - large_01;
  - mossy_01;
  - cluster_01 to cluster_03;
  - debris_04.
- **Thin slivers:** small_01 and debris_04 rubble each include a flat sliver only 1–2 px tall.
- **Not on the base:** large_02's rubble ends on row 102, 1 px above the base.
- **Request:** a low, compact heap of broken pieces, solid in the middle, resting on row 103 across most of its width, at roughly 25–35% of the rock's pixels. The current amount is fine.

### 4.4 Cracks are hard to see at gameplay size

- **How much changes:** the cracked stage changes only 6–21 px of a rock (heavily cracked: 19–71 px), drawn as 1 px dark lines.
- **At 1×:** cracked is barely distinguishable from intact on small, medium and debris rocks (`01_all_stages_1x.png`). Heavily cracked reads only on the larger rocks.
- **At 3×:** they read well (`01b_all_stages_3x.png`).
- **Request (artistic call):** slightly bolder or longer cracks on the small, medium and debris rocks, perhaps with a lighter edge on one side.

### 4.5 Loose specks

- **Where:** cluster_04's breaking frame has loose specks of 4 px or less, marked yellow on `06b`. No other stage has any.

### 4.6 Rubble shadow (no art needed)

- **No rubble shadow was supplied.** As the README asked, the R1 shadow is reused, shrunk to 60% and faded to 60%.
- **Changing it:** the values are in `scripts/r3a_library.gd` (`RUBBLE_SHADOW_SCALE`, `RUBBLE_SHADOW_ALPHA`).
- **Effect:** at gameplay size it sits under the rubble without showing past it on any grass. Dedicated rubble shadows could replace it later.

## 5. Screenshots (`docs/env002_r3a/`)

| File | Shows |
| --- | --- |
| `01_all_stages_1x.png` | all 17 rocks at gameplay size: R1 as approved, then intact, cracked, heavy, breaking, rubble |
| `01b_all_stages_3x.png` | the same at 3× (camera zoom, nearest filtering), 2880×1920 |
| `02_five_grasses_intact_heavy_rubble_1x.png`, `02b_…_3x.png` | 9 rocks on all five grasses: intact, heavily cracked, rubble |
| `03_five_grasses_cracked_breaking_rubble_1x.png`, `03b_…_3x.png` | the same rocks: cracked, breaking, rubble |
| `04_compare_1x_and_3x.png` | one area at gameplay size and at 3× |
| `05_collision_and_ysort_debug_4x.png`, `05b_debug_overview_1x.png` | footprints, sort points, and farmers walked into rocks in each stage, including through rubble |
| `06a_defects_4x.png`, `06b_defects_4x.png` | every stage at 4× on magenta, with the base line, straight bands, sinking, specks and floating rubble marked |

## 6. What's needed for approval

1. **Breaking:** irregular fractures instead of the straight band, with nothing below row 103 (4.1, 4.2).
2. **Rubble:** a compact heap resting on the base, with no floating pieces or slivers (4.3).
3. **Cracks** (optional, an artistic call): slightly more visible on the small rocks (4.4).
4. **Specks:** remove the specks in cluster_04's breaking frame (4.5).

**Intact frames:** these are already correct and shouldn't change.

**Waiting for review.**
